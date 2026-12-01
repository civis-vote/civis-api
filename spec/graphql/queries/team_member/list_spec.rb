require 'rails_helper'

RSpec.describe Queries::TeamMember::List, type: :graphql do
  let!(:team_member) { create(:team_member, member_type: :team) }
  let!(:advisor) { create(:team_member, member_type: :advisory) }
  let!(:inactive) { create(:team_member, status: :inactive) }

  let(:query) do
    <<~GQL
      query ListTeamMembers($memberTypeFilter: TeamMemberTypes, $page: Int, $perPage: Int) {
        teamMemberList(memberTypeFilter: $memberTypeFilter, page: $page, perPage: $perPage) {
          data { id name memberType }
          paging { totalItems }
        }
      }
    GQL
  end

  let(:result) { gql_execute(query, variables: {}, context: {}) }
  let(:listed) { result.dig('data', 'teamMemberList') }
  let(:listed_ids) { listed['data'].map { |m| m['id'].to_i } }

  it 'lists all active members when the filter is omitted' do
    expect(listed_ids).to contain_exactly(team_member.id, advisor.id)
    expect(listed_ids).not_to include(inactive.id)
  end

  it 'lists team members only when filtered' do
    result = gql_execute(query, variables: { memberTypeFilter: 'team' }, context: {})
    ids = result.dig('data', 'teamMemberList', 'data').map { |m| m['id'].to_i }

    expect(ids).to eq([team_member.id])
  end

  it 'lists advisors when asked' do
    result = gql_execute(query, variables: { memberTypeFilter: 'advisory' }, context: {})
    ids = result.dig('data', 'teamMemberList', 'data').map { |m| m['id'].to_i }

    expect(ids).to eq([advisor.id])
  end
end
