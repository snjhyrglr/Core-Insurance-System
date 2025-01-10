class LinkedPfrsAccount < ApplicationRecord
  attr_accessor :aid, :atype

  belongs_to :account, class_name: "Treasury::Account"
  belongs_to :pfrs_account, class_name: "Treasury::PfrsAccount"
end
