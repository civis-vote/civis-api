require 'rails_helper'

RSpec.describe Location, type: :model do
  let(:state) { create(:location, name: 'Maharashtra', location_type: :state) }
  let!(:city) { create(:location, name: 'Aamdi', location_type: :city, parent: state) }

  describe '#parent_name' do
    it "returns the parent's name" do
      expect(city.parent_name).to eq('Maharashtra')
    end

    it 'is nil without a parent' do
      expect(state.parent_name).to be_nil
    end
  end

  describe 'CM Admin export' do
    let(:rows) do
      catalyst_export_rows(Location.order(:id),
                           columns: %w[_record_url id name location_type parent_name is_international_city])
    end
    let(:city_row) { rows.find { |row| row['System ID'].to_s == city.id.to_s } }
    let(:state_row) { rows.find { |row| row['System ID'].to_s == state.id.to_s } }

    it 'exports the columns in the index order' do
      expect(rows.first.keys).to eq(['URL', 'System ID', 'Name', 'Type', 'Parent', 'International City'])
    end

    it "exports the city's state as Parent and keeps its own Name" do
      expect(city_row).to include('Name' => 'Aamdi', 'Type' => 'City', 'Parent' => 'Maharashtra')
    end

    it 'leaves Parent blank for a location without a parent' do
      expect(state_row['Name']).to eq('Maharashtra')
      expect(state_row['Parent']).to be_blank
    end
  end
end
