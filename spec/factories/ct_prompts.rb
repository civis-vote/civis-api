FactoryBot.define do
  factory :ct_prompt, class: "Catalyst::Prompt" do
    name { "Prompt #{SecureRandom.hex(6)}" }
    slug { "prompt-#{SecureRandom.hex(6)}" }
  end
end
