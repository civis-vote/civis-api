FactoryBot.define do
  factory :ct_permission, class: "Catalyst::Permission" do
    ct_role
    action_name { 'index' }
    ar_model_name { 'Wordindex' }
    scope_name { 'all' }
  end
end
