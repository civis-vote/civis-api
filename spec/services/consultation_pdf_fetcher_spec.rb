require 'rails_helper'

RSpec.describe ConsultationPdfFetcher do
  it 'rejects URLs that are not http or https' do
    expect { described_class.download('ftp://example.com/file.pdf') { nil } }
      .to raise_error(described_class::Error, 'URL must start with http:// or https://')
  end

  it 'refuses to fetch from private network addresses' do
    allow(Resolv).to receive(:getaddress).with('internal.example').and_return('10.0.0.5')

    expect { described_class.download('http://internal.example/file.pdf') { nil } }
      .to raise_error(described_class::Error, 'URL points to a private network address')
  end

  it 'refuses localhost' do
    expect { described_class.download('http://127.0.0.1/file.pdf') { nil } }
      .to raise_error(described_class::Error, 'URL points to a private network address')
  end
end
