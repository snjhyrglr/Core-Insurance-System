class DeniedAgreement < ApplicationRecord
  belongs_to :cooperative
  belongs_to :plan
end
