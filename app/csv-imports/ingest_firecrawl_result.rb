# Bulk-creates consultations from the Firecrawl sourcing sheet (CSV or Excel).
#
# Each row is handled on its own: a bad row, or a PDF that cannot be fetched,
# is reported in the import's error list without affecting the other rows.
# Rows whose Consultation ID already exists update that consultation.
#
# Besides the mandatory fields, Theme / Secondary Theme are linked to existing
# themes, Summary fills the English summary when no AI summary is requested, and
# Secondary Source URL is tried when the main URL is not a PDF. Other columns
# are ignored.
class IngestFirecrawlResult < Catalyst::BaseImporter
  COLUMNS = {
    external_import_id: 'Consultation ID',
    title: 'Consultation Name',
    deadline: 'Deadline',
    department: 'Issuing Authority',
    source_pdf_url: 'Primary Source URL',
    generate_ai_summary: 'Generate AI Summary',
    theme: 'Theme',
    secondary_theme: 'Secondary Theme',
    summary: 'Summary',
    secondary_source_url: 'Secondary Source URL'
  }.freeze

  required_headers COLUMNS.values_at(:title, :deadline, :department, :source_pdf_url, :generate_ai_summary)

  YES_VALUES = %w[yes y true 1].freeze
  NO_VALUES = %w[no n false 0].freeze
  DEADLINE_TIME_ZONE = 'Asia/Kolkata'.freeze

  private

  def process_row(row, line_number)
    fields = extract_fields(row)
    errors = validation_errors(fields)
    return report_error(line_number, identifier_for(row), errors.join(', ')) if errors.any?

    consultation = save_consultation(fields)
    pdf_attached = pdf_needed?(consultation) && attach_pdf(consultation, fields).present?
    queue_ai_summary(consultation, pdf_attached) if fields[:generate_ai_summary]
    true
  rescue ConsultationPdfFetcher::Error => e
    report_error(line_number, identifier_for(row),
                 "Consultation ##{consultation.id} was saved, but its PDF could not be attached: #{e.message}")
  end

  def extract_fields(row)
    raw = COLUMNS.transform_values { |header| row[header] }
    raw.merge(
      deadline: parse_deadline(raw[:deadline]),
      department: find_department(raw[:department]),
      generate_ai_summary: parse_flag(raw[:generate_ai_summary]),
      generate_ai_summary_raw: raw[:generate_ai_summary]
    )
  end

  def validation_errors(fields)
    errors = []
    errors << 'Primary Source URL must start with http:// or https://' if fields[:source_pdf_url].present? && !http_url?(fields[:source_pdf_url])
    if fields[:generate_ai_summary_raw].present? && fields[:generate_ai_summary].nil?
      errors << "Generate AI Summary must be Yes or No, got '#{fields[:generate_ai_summary_raw]}'"
    end
    errors
  end

  def save_consultation(fields)
    consultation = (::Consultation.find_by(external_import_id: fields[:external_import_id]) if fields[:external_import_id]) ||
                   ::Consultation.new(external_import_id: fields[:external_import_id])
    themes = find_themes(fields[:theme], fields[:secondary_theme])
    consultation.assign_attributes(
      title: fields[:title],
      response_deadline: fields[:deadline],
      department: fields[:department]
    )
    if !fields[:generate_ai_summary] && fields[:summary].present? && consultation.english_summary.blank?
      consultation.english_summary = "<p>#{ERB::Util.html_escape(fields[:summary])}</p>"
    end
    @pdf_url_changed = consultation.url != fields[:source_pdf_url]
    consultation.url = fields[:source_pdf_url]
    consultation.save!
    consultation.themes |= themes
    consultation
  end

  # Fetch when nothing is attached yet, or the source URL has changed.
  def pdf_needed?(consultation)
    !consultation.consultation_pdf.attached? || @pdf_url_changed
  end

  # Tries the source URL, then the secondary URL; raises the last error if neither
  # is a PDF. A row with no URL is imported without a PDF.
  def attach_pdf(consultation, fields)
    urls = [fields[:source_pdf_url], fields[:secondary_source_url]].select { |url| url.present? && http_url?(url) }.uniq
    return if urls.empty?

    *fallbacks, last = urls
    fallbacks.each do |url|
      return download_pdf(consultation, url)
    rescue ConsultationPdfFetcher::Error
      next
    end
    download_pdf(consultation, last)
  end

  def download_pdf(consultation, url)
    ConsultationPdfFetcher.download(url) do |io, filename|
      consultation.consultation_pdf.attach(io:, filename:, content_type: 'application/pdf')
    end
  end

  def queue_ai_summary(consultation, pdf_attached)
    return unless consultation.consultation_pdf.attached? && (pdf_attached || consultation.ai_summary.blank?)

    ConsultationPdfSummaryJob.perform_later(consultation)
  end

  def identifier_for(row)
    row[COLUMNS[:external_import_id]].presence || row[COLUMNS[:title]].presence || '-'
  end

  # The deadline is the end of that day in IST.
  def parse_deadline(value)
    date = parse_date(value)
    ActiveSupport::TimeZone[DEADLINE_TIME_ZONE].local(date.year, date.month, date.day).end_of_day if date
  end

  # Accepts ISO dates, dd/mm/yyyy and written dates ("10 September 2026").
  # Catalyst::BaseImporter already turns Excel date cells into ISO dates.
  def parse_date(value)
    return if value.blank?

    value.match?(%r{\A\d{1,2}/\d{1,2}/\d{4}\z}) ? Date.strptime(value, '%d/%m/%Y') : Date.parse(value)
  rescue ArgumentError, RangeError
    nil
  end

  # Theme cells may hold several names separated by ';'. Names that match no
  # existing theme are skipped.
  def find_themes(*values)
    names = values.compact.flat_map { |value| value.split(';') }.map(&:squish).compact_blank
    @themes ||= ::Theme.all.index_by { |theme| theme.name.to_s.squish.downcase }
    names.filter_map { |name| @themes[name.downcase] }.uniq
  end

  # A blank cell means No. Catalyst::BaseImporter has already trimmed the value.
  def parse_flag(value)
    return false if value.blank?
    return true if YES_VALUES.include?(value.downcase)

    false if NO_VALUES.include?(value.downcase)
  end

  def find_department(name)
    return if name.blank?

    @departments ||= {}
    key = name.squish.downcase
    return @departments[key] if @departments.key?(key)

    @departments[key] = ::Department.where("LOWER(TRIM(name)) = ?", key).order(is_approved: :desc, id: :asc).first
  end

  def http_url?(value)
    URI.parse(value).then { |uri| uri.is_a?(URI::HTTP) && uri.host.present? }
  rescue URI::InvalidURIError
    false
  end
end
