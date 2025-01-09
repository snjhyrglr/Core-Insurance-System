class PfrsGeneralLedger < ApplicationRecord
  belongs_to :ledgerable, polymorphic: true
  belongs_to :account, class_name: "Treasury::PfrsAccount"
end
