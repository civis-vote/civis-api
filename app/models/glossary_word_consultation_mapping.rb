class GlossaryWordConsultationMapping < ApplicationRecord
  include Paginator
  include Catalyst::Admin::GlossaryWordConsultationMapping

  validates :consultation_id, presence: true
  validates :glossary_id, presence: true

  belongs_to :consultation
  belongs_to :glossary, class_name: 'Wordindex', foreign_key: 'glossary_id'

  delegate :title, to: :consultation, prefix: true, allow_nil: true
  delegate :word, to: :glossary, prefix: true, allow_nil: true

  scope :order_by_id, -> { order(consultation_id: :asc) }
  scope :search, lambda { |query|
    return nil if query.blank?

    terms = query.to_s.split(/\s+/)
    joins(:glossary).where(
      terms.map { |_term| '(LOWER(wordindices.word) LIKE ? OR LOWER(wordindices.description) LIKE ?)' }.join(' OR '),
      *terms.flat_map { |term| ["%#{term}%", "%#{term}%"] }
    )
  }

  scope :sort_records, lambda { |sort, sort_direction = "asc"|
    return nil if sort.blank?

    direction = sort_direction.to_s.casecmp('desc').zero? ? 'desc' : 'asc'
    if sort.to_s == 'word'
      joins(:glossary).order("wordindices.word #{direction}")
    else
      order("glossary_word_consultation_mappings.#{sort} #{direction}")
    end
  }
end
