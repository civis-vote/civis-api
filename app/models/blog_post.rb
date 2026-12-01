class BlogPost < ApplicationRecord
  has_paper_trail

  include Trackable
  include Paginator
  include Catalyst::Admin::BlogPost

  enum :status, %i[draft published archived]

  has_one_attached :featured_image
  has_rich_text :content

  belongs_to :blog_category
  belongs_to :consultation, optional: true

  validates :title, presence: true, uniqueness: { case_sensitive: false }
  validates :slug, uniqueness: true, allow_nil: true
  validate :consultation_cannot_be_reassigned, if: :will_save_change_to_consultation_id?

  before_save :set_slug, if: :will_save_change_to_title?

  delegate :name, to: :blog_category, prefix: true, allow_nil: true

  scope :search, lambda { |query|
    return nil if query.blank?

    # "*" acts as a wildcard; every term is wrapped in "%" and matched against title or description
    terms = query.downcase.split(/\s+/).map { |term| "%#{term.tr('*', '%')}%".squeeze("%") }
    where(
      Array.new(terms.size, "(LOWER(title) LIKE ? OR LOWER(description) LIKE ?)").join(" OR "),
      *terms.flat_map { |term| [term, term] }
    )
  }

  scope :blog_category_filter, ->(blog_category_id) { where(blog_category_id:) if blog_category_id.present? }
  scope :year_filter, ->(year) { where("EXTRACT(YEAR FROM published_at) = ?", year) if year.present? }

  scope :sort_records, lambda { |sort, sort_direction = "asc"|
    return nil if sort.blank?

    direction = sort_direction.presence || "asc"
    order("#{sort} #{direction}, id asc")
  }

  def self.published_years
    published.where.not(published_at: nil)
             .distinct.pluck(Arel.sql("EXTRACT(YEAR FROM published_at)::int")).sort.reverse
  end

  def publish
    update!(status: :published, published_at: Time.current, archived_at: nil)
  end

  def archive
    update!(status: :archived, archived_at: Time.current)
  end

  private

  def consultation_cannot_be_reassigned
    previous = consultation_id_in_database
    return unless previous.present? && consultation_id.present? && previous != consultation_id

    errors.add(:consultation_id, 'is already linked to another consultation')
  end

  def set_slug
    base = title.parameterize
    slug = base
    counter = 2
    while BlogPost.where(slug:).where.not(id:).exists?
      slug = "#{base}-#{counter}"
      counter += 1
    end
    self.slug = slug
  end
end
