require 'rails_helper'

RSpec.describe Department, type: :model do
  let(:admin) { create(:user, role: :admin) }

  # set_created_by stamps created_by from Current.user, and approving awards the
  # creator points — both need a signed-in user.
  before { Current.user = admin }
  after { Current.reset }

  def create_department(attrs = {})
    Department.create!({
      name: "Dept #{SecureRandom.hex(4)}", level: :national, is_approved: true,
      department_contacts_attributes: [{ contact_type: :primary, email: 'dept@test.com' }]
    }.merge(attrs))
  end

  describe 'validations' do
    it 'needs a name and a level' do
      expect(Department.new).not_to be_valid
    end

    it 'needs a primary contact' do
      expect(Department.new(name: 'No contact', level: :national)).not_to be_valid
    end

    it 'accepts a nullable body_type constant of type body_type and rejects other constant types' do
      body_type = Constant.create!(name: 'Ministry', constant_type: :body_type)
      segment = Constant.create!(name: 'Urban', constant_type: :segment)

      expect(create_department(body_type: nil).body_type).to be_nil
      expect(create_department(body_type: body_type).body_type_name).to eq('Ministry')

      invalid = create_department
      invalid.body_type = segment
      expect(invalid).not_to be_valid
      expect(invalid.errors[:body_type]).to include('must be a body type constant')
    end

    it 'nullifies body_type_id when the referenced body type constant is deleted' do
      body_type = Constant.create!(name: 'Ministry', constant_type: :body_type)
      department = create_department(body_type: body_type)

      expect { body_type.destroy! }.not_to raise_error
      expect(department.reload.body_type_id).to be_nil
    end
  end

  describe 'government_level' do
    it 'supports all 7 nullable values without affecting level' do
      expect(Department.government_levels.keys).to eq(
        %w[central state local parliament judiciary non_government international]
      )
      expect(Department.levels.keys).to eq(%w[national state local])

      department = create_department(level: :national, government_level: :international)
      expect(department).to be_national
      expect(department).to be_government_level_international
      expect(create_department(government_level: nil).government_level).to be_nil
    end
  end

  describe 'contacts' do
    it 'finds the primary and secondary contacts' do
      department = create_department(department_contacts_attributes: [
                                       { contact_type: :primary, email: 'primary@test.com' },
                                       { contact_type: :secondary, email: 'secondary@test.com' }
                                     ])

      expect(department.primary_contact.email).to eq('primary@test.com')
      expect(department.secondary_contact.email).to eq('secondary@test.com')
    end
  end

  describe 'scopes' do
    it 'filters approved departments' do
      approved = create_department
      create_department(is_approved: false)

      expect(Department.approved).to include(approved)
    end

    it 'searches by name' do
      department = create_department(name: 'Ministry of Health')

      expect(Department.search('health')).to include(department)
    end
  end

  describe '#approve and #reject' do
    it 'stamps the approver and approval time' do
      department = create_department(is_approved: false)

      department.approve

      expect(department.reload).to be_is_approved
      expect(department.approved_by_id).to eq(admin.id)
      expect(department.approved_at).to be_present
    end

    it 'stamps the rejecter and rejection time' do
      department = create_department

      department.reject

      expect(department.reload.is_approved).to be(false)
      expect(department.rejected_by_id).to eq(admin.id)
      expect(department.rejected_at).to be_present
    end
  end

  describe '#status' do
    it 'reflects the approval flag' do
      expect(create_department.status).to eq('approved')
      expect(create_department(is_approved: false).status).to eq('not_approved')
    end
  end
end
