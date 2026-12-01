module Types
  module Objects
    class ImpactStats < BaseObject
      graphql_name "ImpactStats"
      description "Platform-wide impact statistics"

      field :consultation_count,	Int, "Number of published or expired consultations", null: false, hash_key: :consultation_count
      field :consultation_response_count,	Int, "Number of consultation responses", null: false, hash_key: :consultation_response_count
      field :consultation_response_distinct_users, Int, "Number of distinct users that responded", null: false,
                                                                                                   hash_key: :consultation_response_distinct_users
      field :total_registered_users,	Int, "Number of registered users", null: false, hash_key: :total_registered_users
    end
  end
end
