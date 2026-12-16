require "roo"

# Imports the Themes and Segments taxonomy columns from the CM Admin update
# exports for departments (CM Admin update - Departments and Officials.xlsx,
# matched on System ID) and organisations (CM Admin update - Organisations and
# partners.xlsx, matched on Id).
#
# Rows with Action = Keep, Rename, Review or "Add new" are imported; Merge and
# Remove rows are skipped. "Add new" records do not exist in the database yet,
# so those rows are skipped (and counted) while their ID cell is blank; once
# the records are created and the IDs filled in, re-running the task imports
# them without editing the Action column.
#
# Imported values replace a record's existing themes and segments. A cell that
# is blank, or holds no recognised value, leaves that record's themes (or
# segments) unchanged. Values outside the canonical lists are reported and
# never created.
#
# Usage:
#   # Pre-flight check (default, writes nothing)
#   bundle exec rails import_records_from_xlsx:department_metadata FILE=/path/to/departments.xlsx
#   bundle exec rails import_records_from_xlsx:organisation_metadata FILE=/path/to/organisations.xlsx
#
#   # Perform the import
#   bundle exec rails import_records_from_xlsx:department_metadata APPLY=1
#   bundle exec rails import_records_from_xlsx:organisation_metadata APPLY=1
#
# Options:
#   FILE=/path/to/file.xlsx   required — path to the export
#   APPLY=1                   write changes (without it the task only reports)
module ImportRecordsFromXlsx
  module XlsxReader
    IMPORT_ACTIONS = ["Keep", "Rename", "Review", "Add new"].freeze

    module_function

    def read_rows(filepath, id_header)
      sheet = Roo::Spreadsheet.open(filepath.to_s).sheet("Sheet1")
      headers = sheet.row(1).map(&:to_s)

      rows = []
      skipped_by_action = Hash.new(0)
      total = 0
      (2..sheet.last_row).each do |i|
        row = headers.zip(sheet.row(i)).to_h

        next if row.values.all?(&:blank?) # skip blank trailing rows

        total += 1
        action = row["Action"].to_s.strip
        unless IMPORT_ACTIONS.include?(action)
          skipped_by_action[action] += 1
          next
        end

        if row[id_header].blank?
          skipped_by_action["#{action} (no ID yet)"] += 1
          next
        end

        rows << {
          id: row[id_header].to_i,
          theme_names: split_cell(row["Themes"]),
          segment_names: split_cell(row["Segments"])
        }
      end

      skipped = Hash.new(0)
      skipped_by_action.each { |action, count| skipped[skipped_group(action)] += count }
      { rows: rows, total: total, skipped_by_action: skipped }
    end

    def skipped_group(action)
      action.start_with?("Merge") ? "Merge" : action
    end

    def split_cell(value)
      return [] if value.blank?

      value.to_s.split(";").map(&:strip).reject(&:empty?)
    end

    def normalize(value)
      value.to_s.strip.gsub(/[\u2018\u2019]/, "'").downcase
    end
  end

  # Per-row theme/segment map operations shared by the plan and apply steps.
  # Themes and segments are handled independently, and a cell with no
  # recognised value (blank, or only unknown values) only skips its own map
  # type, so a bad cell never wipes a record's existing maps.
  module RowMaps
    module_function

    # Canonical names for the recognised values in a cell; unknown values are
    # dropped (they are reported separately).
    def matched_names(names, by_normalized)
      names.filter_map { |n| by_normalized[XlsxReader.normalize(n)] }.uniq
    end

    def change_counts(row, record, theme_by_normalized, segment_by_normalized, existing_themes, existing_segments)
      counts = Hash.new(0)

      desired_names = matched_names(row[:theme_names], theme_by_normalized)
      unless desired_names.empty?
        desired_ids = desired_names.map { |n| existing_themes[n] || ::Theme.new(name: n) }.map(&:id)
        current_ids = record.themes.pluck(:id)
        counts[:theme_adds] = (desired_ids - current_ids).size
        counts[:theme_removes] = (current_ids - desired_ids).size
      end

      desired_names = matched_names(row[:segment_names], segment_by_normalized)
      unless desired_names.empty?
        desired_ids = desired_names.map { |n| existing_segments[XlsxReader.normalize(n)]&.first || ::Constant.new(name: n) }.map(&:id)
        current_ids = record.segments.pluck(:id)
        counts[:segment_adds] = (desired_ids - current_ids).size
        counts[:segment_removes] = (current_ids - desired_ids).size
      end

      counts
    end

    def replace_theme_maps(record, theme_names, theme_by_normalized, existing_themes)
      desired_themes = matched_names(theme_names, theme_by_normalized).filter_map { |n| existing_themes[n] }
      return if desired_themes.empty?

      record.theme_maps.where.not(theme_id: desired_themes.map(&:id)).destroy_all
      desired_themes.each { |theme| ::ThemeMap.find_or_create_by!(theme: theme, mappable: record) }
    end

    def replace_segment_maps(record, segment_names, segment_by_normalized, existing_segments)
      desired_segments = matched_names(segment_names, segment_by_normalized)
                         .filter_map { |n| existing_segments[XlsxReader.normalize(n)]&.first }
      return if desired_segments.empty?

      segment_maps = record.constant_maps.joins(:constant).where(constants: { constant_type: :segment })
      segment_maps.where.not(constant_id: desired_segments.map(&:id)).destroy_all
      desired_segments.each { |segment| ::ConstantMap.find_or_create_by!(constant: segment, mappable: record) }
    end
  end

  module DepartmentOrganisationMetadata
    module_function

    def import(filepath:, id_header:, model:, mappable_type:, apply:)
      unless File.exist?(filepath)
        puts "ERROR: Source file not found at #{filepath}"
        puts "       Pass FILE=/path/to/file.xlsx or drop the file at imports/"
        exit 1
      end

      unless ActiveRecord::Base.connection.table_exists?(:theme_maps)
        puts "ERROR: theme_maps table does not exist in this database."
        puts "       The database predates the themes work; run `bundle exec rails db:migrate` first."
        exit 1
      end

      puts "Source: #{filepath}"
      puts "Mode:   #{apply ? 'APPLY (writes changes)' : 'DRY RUN (no changes written)'}"
      puts ""

      data = XlsxReader.read_rows(filepath, id_header)
      rows = data[:rows]
      puts "Excel rows: #{data[:total]} (importable: #{rows.size}, skipped: #{data[:skipped_by_action].values.sum})"
      puts data[:skipped_by_action].map { |action, count| "  #{action}: #{count}" }.join("\n")
      puts ""

      theme_by_normalized = ::Theme::CIVIS_THEME_NAMES.index_by { |n| XlsxReader.normalize(n) }
      segment_by_normalized = ::Constant::SEGMENT_NAMES.index_by { |n| XlsxReader.normalize(n) }

      records = model.where(id: rows.map { |r| r[:id] }).index_by(&:id)
      existing_themes = ::Theme.all.index_by(&:name)
      existing_segments = ::Constant.where(constant_type: :segment).group_by { |c| XlsxReader.normalize(c.name) }

      missing_ids = rows.map { |r| r[:id] } - records.keys
      puts "VALIDATION:"
      puts "  Rows matched in DB: #{rows.size - missing_ids.size}"
      puts "  #{mappable_type} rows missing from DB: #{missing_ids.size}"
      missing_ids.first(10).each { |id| puts "    id #{id} does not exist" }

      unknown_themes = rows.flat_map { |r| r[:theme_names] }.uniq.reject { |n| theme_by_normalized[XlsxReader.normalize(n)] }
      puts "  Theme values not in CIVIS_THEME_NAMES: #{unknown_themes.size} -> #{unknown_themes.inspect}"

      unknown_segments = rows.flat_map { |r| r[:segment_names] }.uniq.reject { |n| segment_by_normalized[XlsxReader.normalize(n)] }
      puts "  Segment values not in CIVIS_SEGMENT_NAMES: #{unknown_segments.size} -> #{unknown_segments.inspect}"

      puts "  Rows with blank or unrecognised Themes (left unchanged): " \
           "#{rows.count { |r| RowMaps.matched_names(r[:theme_names], theme_by_normalized).empty? }}"
      puts "  Rows with blank or unrecognised Segments (left unchanged): " \
           "#{rows.count { |r| RowMaps.matched_names(r[:segment_names], segment_by_normalized).empty? }}"
      puts ""

      themes_to_create = ::Theme::CIVIS_THEME_NAMES.reject { |n| existing_themes[n] }
      segments_to_create = ::Constant::SEGMENT_NAMES.reject { |n| existing_segments[XlsxReader.normalize(n)] }

      counts = Hash.new(0)
      rows.each do |row|
        record = records[row[:id]]
        next unless record

        row_counts = RowMaps.change_counts(row, record, theme_by_normalized, segment_by_normalized, existing_themes, existing_segments)
        row_counts.each { |key, value| counts[key] += value }
      end

      puts "PLAN:"
      puts "  Themes to create:   #{themes_to_create.size}"
      puts "  Segments to create: #{segments_to_create.size}"
      puts "  #{mappable_type} theme map rows to add:    #{counts[:theme_adds]}"
      puts "  #{mappable_type} theme map rows to remove:  #{counts[:theme_removes]}"
      puts "  #{mappable_type} segment map rows to add:    #{counts[:segment_adds]}"
      puts "  #{mappable_type} segment map rows to remove: #{counts[:segment_removes]}"
      puts ""

      return unless apply

      ActiveRecord::Base.transaction do
        themes_to_create.each do |name|
          theme = ::Theme.with_deleted.find_by(name: name)
          if theme
            theme.restore
            theme.update!(icon_name: ::Theme::CIVIS_THEMES[name]) if theme.icon_name.blank?
          else
            theme = ::Theme.create!(name: name, icon_name: ::Theme::CIVIS_THEMES[name])
          end
          existing_themes[name] = theme
        end
        segments_to_create.each { |name| existing_segments[XlsxReader.normalize(name)] = [::Constant.create!(name: name, constant_type: :segment)] }

        rows.each do |row|
          record = records[row[:id]]
          next unless record

          RowMaps.replace_theme_maps(record, row[:theme_names], theme_by_normalized, existing_themes)
          RowMaps.replace_segment_maps(record, row[:segment_names], segment_by_normalized, existing_segments)
        end
      end

      theme_map_count = ::ThemeMap.where(mappable_type: mappable_type).count
      segment_map_scope = ::ConstantMap.joins(:constant).where(mappable_type: mappable_type, constants: { constant_type: :segment })
      puts "IMPORT COMPLETE"
      puts "  #{mappable_type} ThemeMaps:    #{theme_map_count}"
      puts "  #{mappable_type} segment maps: #{segment_map_scope.count}"
    end
  end
end

namespace :import_records_from_xlsx do
  desc "Import themes and segments from the departments and officials export"
  task department_metadata: :environment do
    unless ENV["FILE"].present?
      puts "ERROR: FILE is required — pass FILE=/path/to/file.xlsx"
      next
    end

    ImportRecordsFromXlsx::DepartmentOrganisationMetadata.import(
      filepath: ENV.fetch("FILE", nil),
      id_header: "System ID",
      model: Department,
      mappable_type: "Department",
      apply: ENV["APPLY"] == "1"
    )
  end

  desc "Import themes and segments from the organisations and partners export"
  task organisation_metadata: :environment do
    unless ENV["FILE"].present?
      puts "ERROR: FILE is required — pass FILE=/path/to/file.xlsx"
      next
    end

    ImportRecordsFromXlsx::DepartmentOrganisationMetadata.import(
      filepath: ENV.fetch("FILE", nil),
      id_header: "Id",
      model: Organisation,
      mappable_type: "Organisation",
      apply: ENV["APPLY"] == "1"
    )
  end
end
