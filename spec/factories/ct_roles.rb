FactoryBot.define do
  factory :ct_role, class: "Catalyst::Role" do
    name { "Role #{SecureRandom.hex(4)}" }
  end
end
