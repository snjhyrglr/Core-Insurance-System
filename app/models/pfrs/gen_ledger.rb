class Pfrs::GenLedger < ApplicationRecord
  belongs_to :ledgerable, polymorphic: true
  belongs_to :pfrs_account, class_name: "Pfrs::IfrsAccount", foreign_key: "pfrs_ifrs_account_id"
  belongs_to :treasury_account, class_name: "Treasury::Account", foreign_key: "treasury_account_id"

  enum entry_types: {
    debit: 0,
    credit: 1,
  }

  enum statuses: {
    pending: 0,
    posted: 1,
    cancel: 2,
  }
end
