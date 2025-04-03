class LppiProposal < ApplicationRecord
  attr_accessor :overage_list

  belongs_to :cooperative
  belongs_to :creator, polymorphic: true
  belongs_to :editor, polymorphic: true

  OVERAGE_LIST = [
    ['66-70', 1],
    ['66-75', 2],
    ['66-80', 3],
  ]
end
