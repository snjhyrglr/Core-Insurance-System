class AgreementRequest < ApplicationRecord
  belongs_to :cooperative
  belongs_to :plan 
  belongs_to :user

  enum status: {
    pending: 0,
    done: 1
  }
end
