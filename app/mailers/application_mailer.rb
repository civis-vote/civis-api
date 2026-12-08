class ApplicationMailer < ActionMailer::Base
  default from: "Civis #{"- #{Rails.env.titleize} " unless Rails.env.production?}<support@platform.civis.vote>"

  layout "mailer"
end
