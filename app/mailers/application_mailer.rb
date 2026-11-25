class ApplicationMailer < ActionMailer::Base
  # Власний код: адреса відправника листів магазину
  default from: "СантехДім <info@santehdim.ua>"
  layout "mailer"
end
