require 'rails_helper'

RSpec.describe 'Consultation Ingest Firecrawl Results', type: :request do
  let(:csv) { "Consultation Title,Deadline,Department,Source PDF URL,Generate AI Summary\n" }
  let(:blob) do
    ActiveStorage::Blob.create_and_upload!(io: StringIO.new(csv), filename: 'firecrawl.csv', content_type: 'text/csv')
  end

  it 'queues an IngestFirecrawlResult file import for the uploaded file' do
    user = catalyst_sign_in

    result = nil
    expect { result = catalyst_run(Consultation, :ingest_firecrawl_results, params: { firecrawl_results_file: blob.signed_id }) }
      .to change(Catalyst::FileImport, :count).by(1)
                                              .and have_enqueued_job(FileImportProcessorJob)

    expect(result).to succeed
    file_import = Catalyst::FileImport.last
    expect(file_import).to have_attributes(associated_model_name: 'Consultation', added_by: user,
                                           action_name: 'ingest_firecrawl_results', import_type: 'custom_importer')
    expect(file_import.import_file.download).to eq(csv)
    # FileImportProcessorJob loads importers with classify.constantize, which singularises the name.
    expect(file_import.importer_class_name.classify.constantize).to eq(IngestFirecrawlResult)
  end

  it 'leaves the regular Import free' do
    expect(Catalyst::Model.find_by(name: 'Consultation').importer).to be_nil
  end
end
