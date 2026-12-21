namespace :import_records_from_array do
  desc "Seed the 15 canonical department body types"
  task body_types: :environment do
    ::Constant::BODY_TYPE_NAMES.each do |name|
      ::Constant.find_or_create_by!(name: name, constant_type: :body_type)
    end

    puts "Body types: #{::Constant.where(constant_type: :body_type).count} total"
  end
end
