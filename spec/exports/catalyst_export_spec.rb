require 'rails_helper'

RSpec.describe 'Catalyst export' do
  let(:file_export) { Catalyst::FileExport.new }

  def export_worksheet(class_name, action_name, columns, records)
    selected_columns = file_export.get_selected_columns(class_name:, action_name:, columns:, table_source_method: nil)
    file_path = Rails.root.join('tmp', "#{class_name.underscore}_export_#{SecureRandom.hex(6)}.xlsx").to_s
    file_export.send(:create_workbook, Catalyst::Model.find_by(name: class_name), records, file_path,
                     selected_columns, action_name)
    sheet = Roo::Excelx.new(file_path).sheet(0)
    { headers: sheet.row(1), rows: (2..sheet.last_row).map { |n| sheet.row(n) } }
  ensure
    File.delete(file_path) if file_path && File.exist?(file_path)
  end

  def values_for(worksheet, header)
    index = worksheet[:headers].index(header)
    worksheet[:rows].map { |row| row[index] }
  end

  describe 'Location' do
    it "exports the parent's name in the Parent column" do
      state = create(:location, name: 'Karnataka', location_type: :state)
      city = create(:location, name: 'Aamdi', location_type: :city, parent: state)

      worksheet = export_worksheet('Location', 'index', %w[name location_type parent_name is_international_city],
                                   Location.where(id: city.id))

      expect(worksheet[:headers]).to eq(['Name', 'Type', 'Parent', 'International City'])
      expect(values_for(worksheet, 'Name')).to eq(['Aamdi'])
      expect(values_for(worksheet, 'Parent')).to eq(['Karnataka'])
    end
  end

  describe 'Respondent' do
    it "exports the user's email in the User column" do
      user = create(:user, email: 'asha.rao@example.com')
      respondent = Respondent.create!(user:, response_round: create(:response_round))

      worksheet = export_worksheet('Respondent', 'index', %w[user_email created_at],
                                   Respondent.where(id: respondent.id))

      expect(worksheet[:headers]).to eq(['User', 'Created At'])
      expect(values_for(worksheet, 'User')).to eq(['asha.rao@example.com'])
    end

    it "exports the user's email in the User column on the consultation respondents tab" do
      user = create(:user, email: 'vikram.rao@example.com')
      respondent = Respondent.create!(user:, response_round: create(:response_round))

      worksheet = export_worksheet('Consultation', 'respondents', %w[user_email created_at],
                                   Respondent.where(id: respondent.id))

      expect(worksheet[:headers]).to eq(['User', 'Created At'])
      expect(values_for(worksheet, 'User')).to eq(['vikram.rao@example.com'])
    end
  end
end
