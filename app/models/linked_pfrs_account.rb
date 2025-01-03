class LinkedPfrsAccount < ApplicationRecord
  belongs_to :account, class_name: "Treasury::Account"
  belongs_to :pfrs_account, class_name: "Treasury::PfrsAccount"
end
