require 'roo'

# Builds a CM Admin export through catalyst's own Exportable code (column selection and
# workbook writing) and reads it back, so specs see exactly the cells an admin downloads.
module CatalystExportHelpers
  # columns: the field names the export form submits, e.g. %w[_record_url id name].
  # Returns an array of row hashes keyed by header.
  def catalyst_export_rows(records, columns:, action_name: 'index', class_name: records.klass.name)
    file_export = Catalyst::FileExport.new
    ct_model = Catalyst::Model.find_by(name: class_name)
    selected = file_export.get_selected_columns(class_name:, action_name:, columns:, table_source_method: nil)
    path = Rails.root.join("tmp/catalyst_export_spec_#{SecureRandom.hex(4)}.xlsx").to_s

    file_export.send(:create_workbook, ct_model, records, path, selected, action_name)
    sheet = Roo::Excelx.new(path).sheet(0)
    headers = sheet.row(1)
    (2..sheet.last_row).map { |i| headers.zip(sheet.row(i)).to_h }
  ensure
    FileUtils.rm_f(path) if path
  end
end

RSpec.configure do |config|
  config.include CatalystExportHelpers
end
