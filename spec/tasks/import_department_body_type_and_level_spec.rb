require "rails_helper"
require "rake"

RSpec.describe "import_records_from_xlsx:department_body_type_and_level" do
  before(:all) do
    Rails.application.load_tasks unless Rake::Task.task_defined?("import_records_from_xlsx:department_body_type_and_level")
  end

  let(:admin) { create(:user, role: :admin) }

  before { Current.user = admin }
  after { Current.reset }

  def build_xlsx(sheet_name, headers, rows)
    file = Tempfile.new(["import_spec", ".xlsx"])
    package = Axlsx::Package.new
    package.workbook.add_worksheet(name: sheet_name) do |sheet|
      sheet.add_row(headers)
      rows.each { |row| sheet.add_row(row) }
    end
    package.serialize(file.path)
    file
  end

  def create_dept(attrs = {})
    Department.create!({
      name: "Dept #{SecureRandom.hex(4)}",
      level: :national,
      is_approved: true,
      department_contacts_attributes: [{ contact_type: :primary, email: "dept@test.com" }]
    }.merge(attrs))
  end

  it "dry-runs without writing, then applies body types and levels on APPLY=1" do
    ministry_dept = create_dept(name: "Ministry of Health", level: :national)
    state_dept = create_dept(name: "State Board", level: :state)
    civis_dept = create_dept(name: "Civis", level: :national, government_level: :central)
    sa_dept = create_dept(id: 258, name: "Department of Basic Education", level: :state)
    bad_body_type_dept = create_dept(name: "Bad body type", level: :national)
    bad_level_dept = create_dept(name: "Bad level", level: :national)

    file = build_xlsx(
      "Departments",
      ["Department ID", "Department", "Body type", "Level", "Civis body type", "Civis level", "Note"],
      [
        [ministry_dept.id, "Ministry of Health", "Ministry", "central", "Union Ministry", "Central", nil],
        [state_dept.id, "State Board", "statutory body", "State", "Board", "State/UT", nil],
        [civis_dept.id, "Civis", nil, nil, "Civis", "Civis", nil],
        [258, "Department of Basic Education", "Department", "international", "Department", "State/UT", nil],
        [bad_body_type_dept.id, "Bad body type", "Totally Unknown Type", "central", nil, nil, nil],
        [bad_level_dept.id, "Bad level", "Regulator", "Unknown Level", nil, nil, nil],
        [999_999, "Missing", "Ministry", "central", nil, nil, nil],
        ["NEW-001", "Not created yet", "Ministry", "central", nil, nil, nil]
      ]
    )

    dry_output = StringIO.new
    expect(ImportRecordsFromXlsx::DepartmentBodyTypeAndLevel.import(filepath: file.path, apply: false, output: dry_output)).to be(true)
    expect(Constant.where(constant_type: :body_type).count).to eq(0)
    expect(ministry_dept.reload.body_type_id).to be_nil
    expect(dry_output.string).to include("DRY RUN")
    expect(dry_output.string).to include("Totally Unknown Type")
    expect(dry_output.string).to include("Unknown Level")
    expect(dry_output.string).to include("999999")
    expect(dry_output.string).to include("NEW-001")

    expect(ImportRecordsFromXlsx::DepartmentBodyTypeAndLevel.import(filepath: file.path, apply: true, output: StringIO.new)).to be(true)
    expect(Constant.where(constant_type: :body_type).count).to eq(15)
    expect(Constant.where(name: "Totally Unknown Type")).to be_empty
    expect(Department.where(id: 999_999)).to be_empty

    expect(ministry_dept.reload).to have_attributes(body_type_name: "Ministry", government_level: "central", level: "national")
    expect(state_dept.reload).to have_attributes(body_type_name: "Statutory body", government_level: "state", level: "state")
    expect(civis_dept.reload).to have_attributes(body_type: nil, government_level: nil)
    expect(sa_dept.reload).to have_attributes(body_type_name: "Department", government_level: "international", level: "state")
    expect(bad_body_type_dept.reload).to have_attributes(body_type: nil, government_level: "central")
    expect(bad_level_dept.reload).to have_attributes(body_type_name: "Regulator", government_level: nil)

    rerun_output = StringIO.new
    ImportRecordsFromXlsx::DepartmentBodyTypeAndLevel.import(filepath: file.path, apply: false, output: rerun_output)
    expect(rerun_output.string).to include("Body types to seed: 0")
    expect(rerun_output.string).to include("Departments to update: 0")
  ensure
    file&.close!
  end

  it "raises when a required column is missing" do
    file = build_xlsx("Departments", ["Department ID", "Body type"], [[1, "Ministry"]])
    expect do
      ImportRecordsFromXlsx::DepartmentBodyTypeAndLevel.import(filepath: file.path, output: StringIO.new)
    end.to raise_error(ArgumentError, /Level/)
  ensure
    file&.close!
  end
end
