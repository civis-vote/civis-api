require "rails_helper"

RSpec.describe "catalyst", type: :request do
  it_behaves_like "valid catalyst model definitions"

  # catalyst registers models for its own tables (comments, emails, support tickets, bot
  # conversations, translations, ...) but this app only routes the ones in included_models.
  not_enabled = Catalyst::Testing.models.map(&:name) -
                Catalyst.config.included_models.map { |model| model.is_a?(String) ? model.classify : model.name }

  it_behaves_like "catalyst pages render", skip: not_enabled
end
