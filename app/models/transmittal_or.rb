class TransmittalOr < ApplicationRecord
  before_save :set_or_number

  belongs_to :transmittal
  belongs_to :transmittable, polymorphic: true

  scope :with_mis_transmittals, -> { joins(:transmittal).where(transmittal: { transmittal_type: :mis }) }

  def global_transmittable
    self.transmittable.to_global_id if self.transmittable.present?
  end

  def global_transmittable=(transmittable)
    self.transmittable = GlobalID::Locator.locate transmittable
  end

  def self.with_ors_already
    where(transmittable_type: ["Remittance", "LoanInsurance::GroupRemit", "BatchRemit"]).pluck(:transmittable_id)
  end

  def self.get_or_transmittal(transmittable)
    find_by(transmittable: transmittable)&.transmittal&.code
  end

  def self.ransackable_associations(auth_object = nil)
    ["transmittal", "transmittable"]
  end

  def self.ransackable_attributes(auth_object = nil)
    ["receipt_number"]
  end

  def get_or_number
    receipt_number
  end

  private
  def set_or_number
    self.receipt_number = self.transmittable.official_receipt if self.transmittal.mis?
  end
end
