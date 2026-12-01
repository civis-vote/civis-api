FactoryBot.define do
  factory :ct_platform_setting, class: "Catalyst::PlatformSetting" do
    name { "Setting #{SecureRandom.hex(6)}" }
    slug { "setting-#{SecureRandom.hex(6)}" }
    description { Faker::Lorem.sentence }
    value { 'test-value' }
  end
end
