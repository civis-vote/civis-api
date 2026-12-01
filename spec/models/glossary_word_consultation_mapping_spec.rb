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
    it 'finds mappings by consultation id' do
      mapping = GlossaryWordConsultationMapping.create!(consultation:, glossary: wordindex)

      expect(GlossaryWordConsultationMapping.search(consultation.id.to_s)).to include(mapping)
    end

    it 'returns everything without a query' do
      mapping = GlossaryWordConsultationMapping.create!(consultation:, glossary: wordindex)

      expect(GlossaryWordConsultationMapping.search(nil)).to include(mapping)
    end
  end
end
