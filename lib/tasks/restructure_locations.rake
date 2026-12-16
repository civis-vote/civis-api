namespace :locations do
  desc "Restructure locations from an import sheet: FILE=path/to/sheet.xlsx [APPLY=1]"
  task restructure: :environment do
    file = ENV.fetch("FILE") { abort "FILE= is required" }
    abort "#{file} not found" unless File.exist?(file)

    LocationRestructure.new(file, apply: ENV["APPLY"] == "1").call
  end
end

class LocationRestructure
  class SkipRow < StandardError; end

  COLUMNS = {
    "Step" => :step,
    "Operation" => :operation,
    "Ref" => :ref,
    "Name" => :name,
    "Location type" => :location_type,
    "Parent ref" => :parent_ref,
    "Alias to add" => :alias_name,
    "Merge into ref" => :merge_into_ref,
    "Merge into name" => :merge_into_name
  }.freeze

  Row = Struct.new(:line, *COLUMNS.values, keyword_init: true)

  def initialize(file, apply:)
    @file = file
    @apply = apply
    @new_ids = {}
    @counts = Hash.new(0)
    @skipped = []
  end

  def call
    puts(@apply ? "Applying #{@file}" : "Dry run of #{@file} (APPLY=1 to write)")
    ActiveRecord::Base.transaction do
      rows.each { |row| process(row) }
      report_checks
      raise ActiveRecord::Rollback unless @apply
    end
    report_summary
  end

  private

  def rows
    sheet = changes_sheet
    header = header_of(sheet)
    rows = ((sheet.first_row + 1)..sheet.last_row).filter_map do |line|
      values = header.zip(sheet.row(line).map { |cell| normalize(cell) }).to_h
      Row.new(line: line, **values.slice(*COLUMNS.keys).transform_keys(COLUMNS)) unless values.values.all?(&:blank?)
    end
    rows.sort_by { |row| [row.step.to_i, row.line] }
  end

  def changes_sheet
    workbook = Roo::Spreadsheet.open(@file)
    sheet = workbook.sheets.map { |name| workbook.sheet(name) }.find { |s| (COLUMNS.keys - header_of(s)).empty? }
    sheet || raise(ArgumentError, "#{@file} has no sheet with the columns #{COLUMNS.keys.join(', ')}")
  end

  def header_of(sheet)
    return [] unless sheet.first_row

    sheet.row(sheet.first_row).map { |cell| cell.to_s.strip }
  end

  def normalize(cell)
    cell.is_a?(Numeric) ? cell.to_i.to_s : cell.to_s.strip
  end

  def process(row)
    case row.operation
    when "add" then add(row)
    when "update" then update(row)
    when "merge" then merge(row)
    when "delete" then delete(row)
    else raise SkipRow, "unknown operation #{row.operation.inspect}"
    end
    @counts[row.operation] += 1
  rescue SkipRow => e
    @skipped << [row, e.message]
    log(row, "SKIPPED: #{e.message}")
  end

  def add(row)
    location = Location.find_or_initialize_by(name: row.name, location_type: row.location_type, parent: parent_for(row))
    created = location.new_record?
    location.save!
    @new_ids[row.ref] = location.id
    log(row, "#{created ? 'created' : 'already exists'} as id #{location.id}")
  end

  def update(row)
    location = find_location(row.ref, row.name, row.alias_name)
    location.assign_attributes(name: row.name, location_type: row.location_type, parent: parent_for(row))
    location.is_international_city = false if location.country?
    add_alias(location, row.alias_name)
    changes = location.changes
    location.save!
    log(row, changes.empty? ? "no change" : describe_changes(changes))
  end

  def merge(row)
    source = find_location(row.ref, row.name)
    target = find_location(row.merge_into_ref, row.merge_into_name)
    raise SkipRow, "cannot merge #{source.id} into itself" if source == target

    moved = references_to(source.id)
    User.where(city_id: source.id).update_all(city_id: target.id)
    Department.with_deleted.where(location_id: source.id).update_all(location_id: target.id)
    Location.where(parent_id: source.id).update_all(parent_id: target.id)
    add_alias(target, row.alias_name)
    target.save!
    source.reload.destroy!
    log(row, "into #{target.id} #{target.name}: moved #{describe_counts(moved)}; deleted #{source.id}")
  end

  def delete(row)
    location = find_location(row.ref, row.name)
    remaining = references_to(location.id).select { |_, count| count.positive? }
    raise SkipRow, "still referenced by #{describe_counts(remaining)}" if remaining.any?

    location.destroy!
    log(row, "deleted")
  end

  def find_location(ref, *names)
    location = Location.find_by(id: resolve(ref))
    raise SkipRow, "ref #{ref} not found" unless location
    unless names.compact_blank.include?(location.name)
      raise SkipRow, "ref #{ref} is named #{location.name.inspect}, expected #{names.compact_blank.join(' or ')}"
    end

    location
  end

  def parent_for(row)
    return if row.parent_ref.blank?

    Location.find_by(id: resolve(row.parent_ref)) || raise(SkipRow, "parent #{row.parent_ref} not found")
  end

  def resolve(ref)
    return @new_ids.fetch(ref) { raise SkipRow, "#{ref} was not created" } if ref.start_with?("NEW-")
    raise SkipRow, "ref #{ref} is a row added by this import" if @new_ids.value?(ref.to_i)

    ref
  end

  def add_alias(location, name)
    return if name.blank? || name == location.name || location.aliases.include?(name)

    location.aliases += [name]
  end

  def references_to(id)
    {
      users: User.where(city_id: id).count,
      departments: Department.with_deleted.where(location_id: id).count,
      children: Location.where(parent_id: id).count
    }
  end

  def describe_counts(counts)
    counts.map { |key, count| "#{count} #{key}" }.join(", ")
  end

  def describe_changes(changes)
    changes.map { |attribute, (from, to)| "#{attribute} #{from.inspect} -> #{to.inspect}" }.join(", ")
  end

  def log(row, message)
    puts "[step #{row.step}] #{row.operation} #{row.ref} #{row.name}: #{message}"
  end

  def report_checks
    india = Location.countries.find_by(name: "India")
    location_ids = Location.select(:id)
    checks = {
      "states and UTs not under India" => Location.states.count - (india ? india.children.states.count : 0),
      "international cities without a country" => Location.where(is_international_city: true, parent_id: nil).count,
      "users pointing at a missing location" =>
        User.where.not(city_id: nil).where.not(city_id: location_ids).count,
      "departments pointing at a missing location" =>
        Department.with_deleted.where.not(location_id: [nil, 0]).where.not(location_id: location_ids).count
    }
    puts "\nChecks"
    checks.each { |label, count| puts "  #{label}: #{count}" }
  end

  def report_summary
    puts "\n#{@apply ? 'Applied' : 'Would apply'}: #{describe_counts(@counts)}"
    puts "Skipped: #{@skipped.size}"
    @skipped.each { |row, reason| puts "  line #{row.line} (#{row.operation} #{row.ref} #{row.name}): #{reason}" }
  end
end
