require "roo"

module ImportRecordsFromXlsx
  # Imports the final body type and government level for each department from the
  # CIV-215 import file. Values in the file are already mapped to the 15 canonical
  # body types and the government_level enum values, so no mapping happens here.
  module DepartmentBodyTypeAndLevel
    SHEET_NAME = "Departments".freeze
    ID_HEADER = "Department ID".freeze
    BODY_TYPE_HEADER = "Body type".freeze
    LEVEL_HEADER = "Level".freeze
    REQUIRED_HEADERS = [ID_HEADER, BODY_TYPE_HEADER, LEVEL_HEADER].freeze

    module_function

    def import(filepath:, apply: false, output: $stdout)
      unless File.exist?(filepath.to_s)
        output.puts "ERROR: File not found at #{filepath}"
        output.puts "       Pass FILE=/path/to/import.xlsx"
        return false
      end

      output.puts "Source: #{filepath}"
      output.puts "Mode:   #{apply ? 'APPLY (writes changes)' : 'DRY RUN (no changes written)'}"
      output.puts ""

      data = read_rows(filepath)
      rows = data[:rows]

      body_types_by_name = ::Constant::BODY_TYPE_NAMES.index_by { |name| normalize(name) }
      level_values = ::Department.government_levels.keys

      departments = ::Department.where(id: rows.map { |r| r[:id] }).index_by(&:id)
      missing_ids = rows.map { |r| r[:id] } - departments.keys
      unmatched_body_types = Hash.new { |h, k| h[k] = [] }
      unmatched_levels = Hash.new { |h, k| h[k] = [] }

      resolved = rows.map do |row|
        body_type_name = nil
        if row[:body_type].present?
          body_type_name = body_types_by_name[normalize(row[:body_type])]
          unmatched_body_types[row[:body_type]] << row[:id] unless body_type_name
        end

        level = nil
        if row[:level].present?
          level = row[:level].downcase if level_values.include?(row[:level].downcase)
          unmatched_levels[row[:level]] << row[:id] unless level
        end

        row.merge(body_type_name: body_type_name, government_level: level,
                  body_type_ok: row[:body_type].blank? || body_type_name.present?,
                  level_ok: row[:level].blank? || level.present?)
      end

      output.puts "Rows in file: #{rows.size}"
      output.puts "  Skipped (invalid Department ID): #{data[:invalid_ids].size} #{data[:invalid_ids].inspect if data[:invalid_ids].any?}"
      output.puts "  Duplicate Department IDs: #{data[:duplicate_ids].inspect}" if data[:duplicate_ids].any?
      output.puts "  Departments matched: #{rows.size - missing_ids.size}"
      output.puts "  Departments not found (not created): #{missing_ids.size} #{missing_ids.inspect if missing_ids.any?}"
      output.puts "  Unmatched body types (not created): #{unmatched_body_types.size}"
      unmatched_body_types.each { |value, ids| output.puts "    #{value.inspect} -> department ids #{ids.inspect}" }
      output.puts "  Unmatched levels (not set): #{unmatched_levels.size}"
      unmatched_levels.each { |value, ids| output.puts "    #{value.inspect} -> department ids #{ids.inspect}" }
      output.puts "  Rows with blank body type: #{rows.count { |r| r[:body_type].blank? }}"
      output.puts "  Rows with blank level: #{rows.count { |r| r[:level].blank? }}"
      output.puts ""

      existing_body_types = ::Constant.where(constant_type: :body_type).index_by { |c| normalize(c.name) }
      body_types_to_create = ::Constant::BODY_TYPE_NAMES.reject { |name| existing_body_types.key?(normalize(name)) }

      planned = resolved.filter_map do |entry|
        department = departments[entry[:id]]
        next unless department

        changes = planned_changes(department, entry, existing_body_types)
        [department, changes] unless changes.empty?
      end
      output.puts "PLAN:"
      output.puts "  Body types to seed: #{body_types_to_create.size}"
      output.puts "  Departments to update: #{planned.size}"
      output.puts "    body_type_id changes: #{planned.count { |_, c| c.key?(:body_type_id) }}"
      output.puts "    government_level changes: #{planned.count { |_, c| c.key?(:government_level) }}"
      output.puts ""

      return true unless apply

      ActiveRecord::Base.transaction do
        body_types_to_create.each do |name|
          existing_body_types[normalize(name)] = ::Constant.find_or_create_by!(name: name, constant_type: :body_type)
        end

        resolved.each do |entry|
          department = departments[entry[:id]]
          next unless department

          changes = planned_changes(department, entry, existing_body_types)
          next if changes.empty?

          department.assign_attributes(changes)
          # Legacy departments may lack a primary contact, so skip full validation;
          # body_type_id only ever points at a body_type constant here.
          department.save!(validate: false)
        end
      end

      output.puts "IMPORT COMPLETE"
      output.puts "  Body types: #{::Constant.where(constant_type: :body_type).count} total"
      output.puts "  Departments with body_type: #{::Department.where.not(body_type_id: nil).count}"
      output.puts "  Departments with government_level: #{::Department.where.not(government_level: nil).count}"
      true
    end

    def read_rows(filepath)
      workbook = Roo::Spreadsheet.open(filepath.to_s)
      sheet_name = workbook.sheets.find { |name| normalize(name) == normalize(SHEET_NAME) } || workbook.sheets.first
      sheet = workbook.sheet(sheet_name)
      empty = { rows: [], invalid_ids: [], duplicate_ids: [] }
      return empty if sheet.last_row.nil? || sheet.last_row < 2

      headers = sheet.row(1).map { |h| normalize(h) }
      missing = REQUIRED_HEADERS.reject { |h| headers.include?(normalize(h)) }
      raise ArgumentError, "Missing required column(s) in '#{sheet_name}': #{missing.join(', ')}" if missing.any?

      id_idx = headers.index(normalize(ID_HEADER))
      body_type_idx = headers.index(normalize(BODY_TYPE_HEADER))
      level_idx = headers.index(normalize(LEVEL_HEADER))

      rows = []
      invalid_ids = []
      (2..sheet.last_row).each do |i|
        values = sheet.row(i)
        next if values.all?(&:blank?)

        id = parse_id(values[id_idx])
        unless id
          invalid_ids << values[id_idx]
          next
        end

        rows << {
          id: id,
          body_type: values[body_type_idx].to_s.strip,
          level: values[level_idx].to_s.strip
        }
      end

      duplicate_ids = rows.map { |r| r[:id] }.tally.select { |_, count| count > 1 }.keys
      { rows: rows, invalid_ids: invalid_ids, duplicate_ids: duplicate_ids }
    end

    # Rows whose value could not be matched are left untouched; blanks clear the field.
    def planned_changes(department, entry, existing_body_types)
      changes = {}

      if entry[:body_type_ok]
        desired_id = entry[:body_type_name] && existing_body_types[normalize(entry[:body_type_name])]&.id
        # Before the body types are seeded (dry run), a named value counts as a change.
        changes[:body_type_id] = desired_id if (entry[:body_type_name] && desired_id.nil?) || department.body_type_id != desired_id
      end

      changes[:government_level] = entry[:government_level] if entry[:level_ok] && department.government_level != entry[:government_level]

      changes
    end

    def parse_id(value)
      case value
      when Integer then value.positive? ? value : nil
      when Float then value.finite? && value == value.to_i && value.positive? ? value.to_i : nil
      else
        str = value.to_s.strip
        str.match?(/\A\d+\z/) && str.to_i.positive? ? str.to_i : nil
      end
    end

    def normalize(value)
      value.to_s.strip.gsub(/[\u2018\u2019]/, "'").downcase
    end
  end
end

namespace :import_records_from_xlsx do
  desc "Import department body types and government levels (FILE=path, APPLY=1 to write)"
  task department_body_type_and_level: :environment do
    unless ENV["FILE"].present?
      puts "ERROR: FILE is required — pass FILE=/path/to/import.xlsx"
      exit 1
    end

    ok = ImportRecordsFromXlsx::DepartmentBodyTypeAndLevel.import(
      filepath: ENV.fetch("FILE"),
      apply: ENV["APPLY"] == "1"
    )
    exit 1 unless ok
  end
end
