class MouSignature < ApplicationRecord
  belongs_to :user
  belongs_to :organisation, optional: true

  validates :agreed, acceptance: { message: lambda do |record, _|
    I18n.t("activerecord.errors.models.mou_signature.attributes.agreed.#{record.agreement_type}")
  end }

  enum :agreement_type, {
    crown: "crown",
    non_crown: "non_crown",
  }
end
