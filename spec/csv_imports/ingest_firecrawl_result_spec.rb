require 'rails_helper'

RSpec::Matchers.define_negated_matcher :not_change, :change
RSpec::Matchers.define_negated_matcher :not_have_enqueued_job, :have_enqueued_job

RSpec.describe IngestFirecrawlResult do
  after { Current.reset }

  let(:admin) { create(:user, role: :admin) }
  let!(:department) { create(:department, name: 'Ministry of Road Transport and Highways') }
  let(:pdf_url) { 'https://example.gov.in/draft.pdf' }
  let(:deadline) { 20.days.from_now.to_date }
  let(:pdf_content) { "%PDF-1.4\n1 0 obj << >> endobj\ntrailer << >>\n%%EOF\n" }

  let(:headers) do
    ['Consultation ID', 'Consultation Name', 'Deadline', 'Issuing Authority', 'Primary Source URL', 'Generate AI Summary']
  end

  before do
    allow(ConsultationPdfFetcher).to receive(:download) do |_url, &block|
      block.call(StringIO.new(pdf_content), 'draft.pdf')
    end
  end

  def row(overrides = {})
    {
      'Consultation ID' => 'CIVIS-2026-0001',
      'Consultation Name' => 'Draft Motor Vehicles Rules',
      'Deadline' => deadline.iso8601,
      'Issuing Authority' => 'Ministry of Road Transport and Highways',
      'Primary Source URL' => pdf_url,
      'Generate AI Summary' => 'Yes'
    }.merge(overrides)
  end

  def run_import(rows, csv_headers: headers)
    csv = CSV.generate do |out|
      out << csv_headers
      rows.each { |r| out << csv_headers.map { |h| r[h] } }
    end
    file_import = Struct.new(:id, :import_file, :added_by).new(1, Struct.new(:download).new(csv), admin)
    described_class.new(file_import:).tap(&:run!)
  end

  it 'creates a consultation with the PDF attached and queues an AI summary' do
    importer = nil
    expect { importer = run_import([row]) }.to change(Consultation, :count).by(1)
                                           .and have_enqueued_job(ConsultationPdfSummaryJob)

    consultation = Consultation.find_by!(external_import_id: 'CIVIS-2026-0001')
    expect(importer.import_status).to eq(:success)
    expect(consultation).to have_attributes(title: 'Draft Motor Vehicles Rules', department:, url: pdf_url,
                                            status: 'submitted', created_by: admin)
    expect(consultation.response_deadline.in_time_zone('Asia/Kolkata').to_date).to eq(deadline)
    expect(consultation.consultation_pdf).to be_attached
  end

  it 'does not queue an AI summary when the flag is No' do
    expect { run_import([row('Generate AI Summary' => 'No')]) }.not_to have_enqueued_job(ConsultationPdfSummaryJob)
    expect(Consultation.find_by!(external_import_id: 'CIVIS-2026-0001').consultation_pdf).to be_attached
  end

  it 'matches the department ignoring case and spaces' do
    sheet_headers = ['Consultation ID', 'Consultation Name', 'Deadline', 'Issuing Authority', 'Primary Source URL',
                     'Generate AI Summary', 'Theme']
    sheet_row = {
      'Consultation ID' => 'CIVIS-2026-0002', 'Consultation Name' => 'Tourist Vehicles Rules',
      'Deadline' => deadline.strftime('%d/%m/%Y'), 'Issuing Authority' => ' ministry of road transport and highways ',
      'Primary Source URL' => pdf_url, 'Generate AI Summary' => 'no', 'Theme' => 'Transport'
    }

    importer = run_import([sheet_row], csv_headers: sheet_headers)

    expect(importer.import_status).to eq(:success)
    consultation = Consultation.find_by!(external_import_id: 'CIVIS-2026-0002')
    expect(consultation.department).to eq(department)
    expect(consultation.response_deadline.in_time_zone('Asia/Kolkata').to_date).to eq(deadline)
  end

  it 'reports missing required headers' do
    importer = run_import([row], csv_headers: headers - ['Primary Source URL'])

    expect(importer.import_status).to eq(:failed)
    expect(importer.invalid_rows.first.errors).to eq('Missing required header(s): Primary Source URL')
  end

  it 'reports invalid rows and still imports the valid ones' do
    rows = [
      row('Consultation ID' => 'BAD-1', 'Consultation Name' => nil),
      row('Consultation ID' => 'BAD-2', 'Deadline' => 'next week', 'Issuing Authority' => 'Unknown Ministry'),
      row('Consultation ID' => 'BAD-3', 'Primary Source URL' => 'ftp://x/y.pdf', 'Generate AI Summary' => 'maybe'),
      row('Consultation ID' => 'GOOD-1')
    ]

    importer = nil
    expect { importer = run_import(rows) }.to change(Consultation, :count).by(1)

    expect(importer.import_status).to eq(:partial_success)
    errors = importer.invalid_rows.to_h { |invalid| [invalid.identifier, invalid.errors] }
    # Title, deadline and department come from the Consultation model's validations;
    # Catalyst::BaseImporter reports the raised error on the row.
    expect(errors['BAD-1']).to eq("Validation failed: Title can't be blank")
    expect(errors['BAD-2']).to include('Department must exist', "Response deadline can't be blank")
    expect(errors['BAD-3']).to eq('Primary Source URL must start with http:// or https://, ' \
                                  "Generate AI Summary must be Yes or No, got 'maybe'")
    expect(importer.invalid_rows.map(&:line_number)).to eq([2, 3, 4])
  end

  it 'treats a blank Generate AI Summary as No' do
    importer = nil
    expect { importer = run_import([row('Generate AI Summary' => nil)]) }
      .to change(Consultation, :count).by(1).and not_have_enqueued_job(ConsultationPdfSummaryJob)

    expect(importer.import_status).to eq(:success)
  end

  it 'imports a row with no source URL, without a PDF or an AI summary' do
    importer = nil
    expect { importer = run_import([row('Primary Source URL' => nil, 'Generate AI Summary' => 'Yes')]) }
      .to change(Consultation, :count).by(1).and not_have_enqueued_job(ConsultationPdfSummaryJob)

    expect(importer.import_status).to eq(:success)
    expect(Consultation.find_by!(external_import_id: 'CIVIS-2026-0001').consultation_pdf).not_to be_attached
    expect(ConsultationPdfFetcher).not_to have_received(:download)
  end

  it 'imports a row whose deadline has passed' do
    importer = run_import([row('Deadline' => 2.days.ago.to_date.iso8601)])

    expect(importer.import_status).to eq(:success)
    expect(Consultation.find_by!(external_import_id: 'CIVIS-2026-0001').response_deadline).to be_past
  end

  it 'keeps the consultation and reports the row when the PDF cannot be fetched' do
    allow(ConsultationPdfFetcher).to receive(:download).with('https://example.gov.in/page')
                                                       .and_raise(ConsultationPdfFetcher::Error, 'URL did not return a PDF file')
    rows = [row('Consultation ID' => 'NO-PDF', 'Primary Source URL' => 'https://example.gov.in/page'), row]

    importer = nil
    expect { importer = run_import(rows) }.to change(Consultation, :count).by(2)
                                          .and have_enqueued_job(ConsultationPdfSummaryJob).exactly(:once)

    no_pdf = Consultation.find_by!(external_import_id: 'NO-PDF')
    expect(no_pdf.consultation_pdf).not_to be_attached
    expect(importer.import_status).to eq(:partial_success)
    expect(importer.invalid_rows.sole.errors)
      .to eq("Consultation ##{no_pdf.id} was saved, but its PDF could not be attached: URL did not return a PDF file")
  end

  context 'with the optional sheet columns' do
    let!(:transport) { create(:theme, name: 'Transport') }
    let(:extra_headers) do
      headers + ['Theme', 'Secondary Theme', 'Summary', 'Secondary Source URL', 'Consultation Type',
                 'Issue/Notification Date', ' Extra details', 'Days Remaining', 'Gazette/Document Ref']
    end
    let(:extra_row) do
      row('Generate AI Summary' => 'No', 'Theme' => 'transport', 'Secondary Theme' => 'Road Safety',
          'Summary' => 'Changes to <permit> rules.', 'Consultation Type' => 'Draft Rules',
          'Issue/Notification Date' => '46245.0', ' Extra details' => 'Short window', 'Days Remaining' => '3',
          'Gazette/Document Ref' => 'G.S.R. 728(E)')
    end

    it 'links matching themes, skips unknown ones and fills the English summary' do
      importer = run_import([extra_row], csv_headers: extra_headers)

      expect(importer.import_status).to eq(:success)
      consultation = Consultation.find_by!(external_import_id: 'CIVIS-2026-0001')
      expect(consultation.themes).to eq([transport])
      expect(consultation.english_summary.to_plain_text).to eq('Changes to <permit> rules.')
    end

    it 'does not use the sheet summary when an AI summary is requested' do
      run_import([extra_row.merge('Generate AI Summary' => 'Yes')], csv_headers: extra_headers)

      expect(Consultation.find_by!(external_import_id: 'CIVIS-2026-0001').english_summary).to be_blank
    end

    it 'falls back to the Secondary Source URL when the main URL is not a PDF' do
      allow(ConsultationPdfFetcher).to receive(:download).with(pdf_url)
                                                         .and_raise(ConsultationPdfFetcher::Error, 'URL did not return a PDF file')
      fallback = 'https://example.gov.in/notice.pdf'

      importer = run_import([extra_row.merge('Secondary Source URL' => fallback)], csv_headers: extra_headers)

      expect(importer.import_status).to eq(:success)
      expect(ConsultationPdfFetcher).to have_received(:download).with(fallback)
      expect(Consultation.find_by!(external_import_id: 'CIVIS-2026-0001').consultation_pdf).to be_attached
    end
  end

  context 'when the Consultation ID already exists' do
    let!(:existing) do
      create(:consultation, external_import_id: 'CIVIS-2026-0001', title: 'Old title', url: pdf_url, department:)
    end

    before do
      existing.consultation_pdf.attach(io: StringIO.new(pdf_content), filename: 'old.pdf', content_type: 'application/pdf')
      existing.update!(ai_summary: '<p>Existing summary</p>')
    end

    it 'updates it without re-fetching an unchanged PDF or re-summarising' do
      expect { run_import([row('Consultation Name' => 'New title')]) }
        .to not_change(Consultation, :count).and not_have_enqueued_job(ConsultationPdfSummaryJob)

      expect(existing.reload.title).to eq('New title')
      expect(ConsultationPdfFetcher).not_to have_received(:download)
    end

    it 're-fetches the PDF and re-summarises when the URL changes' do
      new_url = 'https://example.gov.in/revised.pdf'
      expect { run_import([row('Primary Source URL' => new_url)]) }.to have_enqueued_job(ConsultationPdfSummaryJob)

      expect(ConsultationPdfFetcher).to have_received(:download).with(new_url)
      expect(existing.reload.url).to eq(new_url)
    end
  end
end
