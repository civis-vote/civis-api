class Location < ApplicationRecord
  has_paper_trail

  include Catalyst::Admin::Location

	has_many :children, class_name: "Location", foreign_key: "parent_id"
  belongs_to :parent, class_name: "Location", optional: true

  delegate :name, to: :parent, prefix: true, allow_nil: true

  enum :location_type, [:city, :state, :district, :country]

  validates :name, :location_type,  presence: true

  scope :alphabetical, -> { order(name: :asc) }
  scope :cities, -> { where(location_type: :city) }
  scope :states, -> { where(location_type: :state) }
  scope :districts, -> { where(location_type: :district) }
  scope :countries, -> { where(location_type: :country) }
  
  scope :location_type_filter, lambda { |location_type, is_international_city|
    return nil unless location_type.present? 
    if is_international_city
      where(location_type: location_type)
    else
      where(location_type: location_type, is_international_city: false)
    end
  }

  scope :parent_filter, lambda { |parent_id|
    return all unless parent_id.present?
    where(parent_id: parent_id)
  }

  scope :search, lambda { |query = nil|
    return nil unless query
    where("name ILIKE :query OR EXISTS (SELECT 1 FROM unnest(aliases) AS alias WHERE alias ILIKE :query)",
          query: "%#{query}%")
  }

end