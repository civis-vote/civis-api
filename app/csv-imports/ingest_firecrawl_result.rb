# Bulk-creates consultations from the Firecrawl sourcing sheet (CSV or Excel).
#
# Each row is handled on its own: a bad row, or a PDF that cannot be fetched,
# is reported in the import's error list without affecting the other rows.
# Rows with an External Import ID that already exists update that consultation.
#
# Besides the mandatory fields, Theme / Secondary Theme are linked to existing
# themes, Summary fills the English summary when no AI summary is requested, and
# Secondary Source URL is tried when the main URL is not a PDF. Other columns
# are ignored.
class IngestFirecrawlResult < Catalyst::BaseImporter
  # Accepted header names for each field (compared case-insensitively). The
  # second names match the columns of the consultation tracking sheet.
  HEADER_ALIASES = {
    external_import_id: ['external import id', 'consultation id'],
    title: ['consultation title', 'consultation name'],
    deadline: ['deadline'],
    department: ['department', 'issuing authority'],
    source_pdf_url: ['source pdf url', 'primary source url'],
    generate_ai_summary: ['generate ai summary'],
    theme: ['theme'],
    secondary_theme: ['secondary theme'],
    summary: ['summary'],
    secondary_source_url: ['secondary source url']
  }.freeze

  REQUIRED_FIELDS = {
    title: 'Consultation Title',
    deadline: 'Deadline',
    department: 'Department',
    source_pdf_url: 'Source PDF URL',
    generate_ai_summary: 'Generate AI Summary'
  }.freeze

  YES_VALUES = %w[yes y true 1].freeze
  NO_VALUES = %w[no n false 0].freeze
  EXCEL_EPOCH = Date.new(1899, 12, 30)
  DEADLINE_TIME_ZONE = 'Asia/Kolkata'.freeze

  private

  def process_row(row, line_number)
    fields = extract_fields(row)
    errors = validation_errors(fields)
    return report_error(line_number, identifier_for(row), errors.join(', ')) if errors.any?

    consultation = save_consultation(fields)
    fetch_pdf = pdf_needed?(consultation)
    attach_pdf(consultation, fields) if fetch_pdf
    queue_ai_summary(consultation, fetch_pdf) if fields[:generate_ai_summary]
    true
  rescue ActiveRecord::RecordInvalid => e
    report_error(line_number, identifier_for(row), e.record.errors.full_messages.join(', '))
  rescue ConsultationPdfFetcher::Error => e
    report_error(line_number, identifier_for(row),
                 "Consultation ##{consultation.id} was saved, but its PDF could not be attached: #{e.message}")
  end

  def extract_fields(row)
    raw = HEADER_ALIASES.keys.index_with { |field| row[header_for(row, field)] }
    raw.merge(
      deadline: parse_deadline(raw[:deadline]),
      deadline_raw: raw[:deadline],
      department: find_department(raw[:department]),
      department_raw: raw[:department],
      generate_ai_summary: parse_flag(raw[:generate_ai_summary]),
      generate_ai_summary_raw: raw[:generate_ai_summary]
    )
  end

  def validation_errors(fields)
    errors = REQUIRED_FIELDS.filter_map do |field, label|
      raw_key = fields.key?(:"#{field}_raw") ? :"#{field}_raw" : field
      "#{label} is required" if fields[raw_key].blank?
    end
    errors << "Deadline '#{fields[:deadline_raw]}' is not a valid date" if fields[:deadline_raw].present? && fields[:deadline].nil?
    errors << 'Deadline must be in the future' if fields[:deadline]&.past?
    errors << "Department '#{fields[:department_raw]}' not found" if fields[:department_raw].present? && fields[:department].nil?
    errors << 'Source PDF URL must start with http:// or https://' if fields[:source_pdf_url].present? && !http_url?(fields[:source_pdf_url])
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

  # Tries the source URL, then the secondary URL; raises the last error if neither is a PDF.
  def attach_pdf(consultation, fields)
    urls = [fields[:source_pdf_url], fields[:secondary_source_url]].select { |url| url.present? && http_url?(url) }.uniq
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
    return unless pdf_attached || consultation.ai_summary.blank?

    ConsultationPdfSummaryJob.perform_later(consultation)
  end

  def header_for(row, field)
    row.keys.find { |key| HEADER_ALIASES[field].include?(normalize_header(key)) }
  end

  def validate_headers!(headers)
    normalized = headers.map { |header| normalize_header(header) }
    missing = REQUIRED_FIELDS.filter_map do |field, label|
      label unless HEADER_ALIASES[field].intersect?(normalized)
    end
    raise InvalidHeaderError, "Missing required header(s): #{missing.join(', ')}" if missing.any?
  end

  def normalize_header(header)
    header.to_s.squish.downcase
  end

  def identifier_for(row)
    row[header_for(row, :external_import_id)].presence || row[header_for(row, :title)].presence || '-'
  end

  # The deadline is the end of that day in IST.
  def parse_deadline(value)
    date = parse_date(value)
    ActiveSupport::TimeZone[DEADLINE_TIME_ZONE].local(date.year, date.month, date.day).end_of_day if date
  end

  # Accepts ISO dates, dd/mm/yyyy, written dates ("10 September 2026") and
  # Excel serial numbers.
  def parse_date(value)
    return if value.blank?

    if value.match?(/\A\d+(\.\d+)?\z/)
      EXCEL_EPOCH + value.to_f.floor
    elsif value.match?(%r{\A\d{1,2}/\d{1,2}/\d{4}\z})
      Date.strptime(value, '%d/%m/%Y')
    else
      Date.parse(value)
    end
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

  def parse_flag(value)
    normalized = value.to_s.strip.downcase
    return true if YES_VALUES.include?(normalized)

    false if NO_VALUES.include?(normalized)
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
