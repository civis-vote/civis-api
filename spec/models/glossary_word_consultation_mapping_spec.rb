require 'rails_helper'

RSpec.describe GlossaryWordConsultationMapping, type: :model do
  let(:consultation) { create(:consultation) }
  let(:wordindex) { create(:wordindex, word: 'Federalism') }

  it 'maps a glossary word to a consultation' do
    mapping = GlossaryWordConsultationMapping.create!(consultation:, glossary: wordindex)

    expect(mapping.consultation).to eq(consultation)
    expect(mapping.glossary).to eq(wordindex)
    expect(mapping.consultation_title).to eq(consultation.title)
    expect(mapping.glossary_word).to eq('Federalism')
  end

  it 'needs a consultation and a glossary word' do
    expect(GlossaryWordConsultationMapping.new).not_to be_valid
  end

  describe '.search' do
    it 'finds mappings by glossary word' do
      mapping = GlossaryWordConsultationMapping.create!(consultation:, glossary: wordindex)

      expect(GlossaryWordConsultationMapping.search('federal')).to include(mapping)
    end

    it 'finds mappings by word description' do
      wordindex.update!(description: 'Power shared between union and states')
      mapping = GlossaryWordConsultationMapping.create!(consultation:, glossary: wordindex)

      expect(GlossaryWordConsultationMapping.search('union')).to include(mapping)
    end

    it 'does not match on consultation id fragments' do
      wordindex.update!(description: 'A system of government')
      GlossaryWordConsultationMapping.create!(consultation:, glossary: wordindex)

      expect(GlossaryWordConsultationMapping.search(consultation.id.to_s)).to be_empty
    end

    it 'returns everything without a query' do
      mapping = GlossaryWordConsultationMapping.create!(consultation:, glossary: wordindex)

      expect(GlossaryWordConsultationMapping.search(nil)).to include(mapping)
    end
  end

  describe '.sort_records' do
    it 'sorts by glossary word without crashing' do
      alpha = create(:wordindex, word: 'Alpha')
      zulu = create(:wordindex, word: 'Zulu')
      GlossaryWordConsultationMapping.create!(consultation:, glossary: zulu)
      GlossaryWordConsultationMapping.create!(consultation:, glossary: alpha)

      ordered = GlossaryWordConsultationMapping.sort_records('word', 'asc')

      expect(ordered.map(&:glossary_word)).to eq(%w[Alpha Zulu])
    end

    it 'sorts by glossary word descending' do
      alpha = create(:wordindex, word: 'Alpha')
      zulu = create(:wordindex, word: 'Zulu')
      GlossaryWordConsultationMapping.create!(consultation:, glossary: zulu)
      GlossaryWordConsultationMapping.create!(consultation:, glossary: alpha)

      ordered = GlossaryWordConsultationMapping.sort_records('word', 'desc')

      expect(ordered.map(&:glossary_word)).to eq(%w[Zulu Alpha])
    end
  end
end
