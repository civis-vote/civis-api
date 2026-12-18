require 'rails_helper'

RSpec.describe ConsultationPdfFetcher::IssuerCache do
  let(:aia_url) { 'http://ca.example.com/intermediate.der' }
  let(:root_key) { OpenSSL::PKey::RSA.new(2048) }
  let(:intermediate_key) { OpenSSL::PKey::RSA.new(2048) }
  let(:root) { build_cert('Test Root', root_key, issuer: nil, is_ca: true) }
  let(:intermediate) { build_cert('Test Intermediate', intermediate_key, issuer: [root, root_key], is_ca: true) }
  let(:leaf) { build_cert('site.example.com', OpenSSL::PKey::RSA.new(2048), issuer: [intermediate, intermediate_key], aia: aia_url) }

  before { described_class.clear }
  after { described_class.clear }

  def build_cert(common_name, key, issuer:, is_ca: false, aia: nil)
    issuer_cert, issuer_key = issuer
    cert = OpenSSL::X509::Certificate.new
    cert.version = 2
    cert.serial = SecureRandom.random_number(2**64)
    cert.subject = OpenSSL::X509::Name.parse("/CN=#{common_name}")
    cert.issuer = issuer_cert ? issuer_cert.subject : cert.subject
    cert.public_key = key.public_key
    cert.not_before = 1.day.ago
    cert.not_after = 1.year.from_now
    extensions = OpenSSL::X509::ExtensionFactory.new(issuer_cert || cert, cert)
    cert.add_extension(extensions.create_extension('basicConstraints', is_ca ? 'CA:TRUE' : 'CA:FALSE', true))
    cert.add_extension(extensions.create_extension('authorityInfoAccess', "caIssuers;URI:#{aia}")) if aia
    cert.sign(issuer_key || key, OpenSSL::Digest.new('SHA256'))
    cert
  end

  def stub_download(cert)
    allow(described_class).to receive(:download_cert).with(aia_url).and_return(cert)
  end

  it 'adds the missing intermediate so the chain can be built to a trusted root' do
    stub_download(intermediate)

    expect(described_class.add_issuer_of(leaf)).to eq(intermediate)

    store = described_class.cert_store
    store.add_cert(root) # stands in for a root from the system trust store
    expect(store.verify(leaf)).to be(true)
  end

  it 'does not trust an added intermediate without a trusted root above it' do
    stub_download(intermediate)
    described_class.add_issuer_of(leaf)

    expect(described_class.cert_store.verify(leaf)).to be(false)
  end

  it 'refuses a self-signed certificate, so a server cannot vouch for itself' do
    self_signed_leaf = build_cert('evil.example.com', root_key, issuer: [root, root_key], aia: aia_url)
    stub_download(root)

    expect(described_class.add_issuer_of(self_signed_leaf)).to be_nil
  end

  it 'refuses a certificate that did not sign the leaf' do
    impostor = build_cert('Test Intermediate', OpenSSL::PKey::RSA.new(2048), issuer: [root, root_key], is_ca: true)
    stub_download(impostor)

    expect(described_class.add_issuer_of(leaf)).to be_nil
  end

  it 'refuses a certificate that is not a CA' do
    not_ca = build_cert('Test Intermediate', intermediate_key, issuer: [root, root_key], is_ca: false)
    stub_download(not_ca)

    expect(described_class.add_issuer_of(leaf)).to be_nil
  end

  it 'returns nil when the certificate has no CA Issuers link' do
    no_aia_leaf = build_cert('site.example.com', OpenSSL::PKey::RSA.new(2048), issuer: [intermediate, intermediate_key])
    allow(described_class).to receive(:download_cert)

    expect(described_class.add_issuer_of(no_aia_leaf)).to be_nil
    expect(described_class).not_to have_received(:download_cert)
  end

  it 'returns nil for an issuer it already has, so retries stop' do
    stub_download(intermediate)

    expect(described_class.add_issuer_of(leaf)).to eq(intermediate)
    expect(described_class.add_issuer_of(leaf)).to be_nil
  end
end
