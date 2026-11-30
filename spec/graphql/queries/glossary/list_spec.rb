require 'rails_helper'

RSpec.describe Queries::Glossary::List, type: :graphql do
  let(:admin) do
    User.create!(first_name: 'Admin', last_name: 'User', email: Faker::Internet.unique.email,
                 password: 'Password@123', role: :admin, confirmed_at: Time.current)
  end

  before { Current.user = admin }
  after { Current.reset }

  let(:department) do
    Department.create!(name: "Dept #{SecureRandom.hex(4)}", level: :national,
                       department_contacts_attributes: [{ contact_type: :primary, email: 'dept@test.com' }])
  end

  let(:consultation) do
    Consultation.create!(title: "Consultation #{SecureRandom.hex(4)}", department: department,
                         response_deadline: 10.days.from_now, question_flow: :question_list)
  end

  let!(:mapping) do
    wordindex = Wordindex.create!(word: "Word #{SecureRandom.hex(4)}", description: 'A glossary word')
    GlossaryWordConsultationMapping.create!(consultation: consultation, glossary: wordindex)
  end

  let(:query) do
    <<~GQL
      query ListGlossary($page: Int, $perPage: Int, $sort: GlossarySorts, $sortDirection: SortDirections, $searchFilter: String) {
        glossaryList(page: $page, perPage: $perPage, sort: $sort, sortDirection: $sortDirection, searchFilter: $searchFilter) {
          data { id consultationId wordindex { word } }
          paging { totalItems }
        }
      }
    GQL
  end

  let(:result) { gql_execute(query, variables: {}, context: {}) }
  let(:listed) { result.dig('data', 'glossaryList') }

  it 'lists glossary mappings' do
    ids = listed['data'].map { |m| m['id'].to_i }

    expect(ids).to include(mapping.id)
    expect(listed['paging']['totalItems']).to eq(1)
  end

  it 'paginates' do
    result = gql_execute(query, variables: { page: 1, perPage: 1 }, context: {})

    expect(result.dig('data', 'glossaryList', 'data').size).to eq(1)
  end

  it 'sorts by word without crashing' do
    result = gql_execute(query, variables: { sort: 'word', sortDirection: 'asc' }, context: {})

    expect(result['errors']).to be_nil
    expect(result.dig('data', 'glossaryList', 'data').size).to eq(1)
  end

  it 'searches glossary words' do
    word = mapping.glossary.word.split.last
    result = gql_execute(query, variables: { searchFilter: word }, context: {})

    expect(result['errors']).to be_nil
    expect(result.dig('data', 'glossaryList', 'paging', 'totalItems')).to eq(1)
  end
end
