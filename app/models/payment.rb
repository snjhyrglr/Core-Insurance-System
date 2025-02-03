class Payment < ApplicationRecord
  mount_uploader :receipt, ReceiptUploader

  belongs_to :payable, polymorphic: true
  # belongs_to :invoice, class_name: "Treasury::CashierEntry", optional: true

  has_many :remarks, as: :remarkable, dependent: :destroy
  # has_many :entries, class_name: "Treasury::CashierEntry", as: :entriable, dependent: :destroy
  # has_one :payment_receipt

  enum status: { for_review: 0, approved: 1, rejected: 2, for_initialize: 3 }

  def to_s
    coop&.name
  end

  def reject
    self.rejected!
    self.payable.reupload_payment!
    Notification.create(notifiable: self.coop, message: "#{self.payable.name} payment rejected. Please see remarks and re-upload proof of payment.")
  end

  def coop
    payable&.agreement&.cooperative
  end

  def plan
    payable.agreement.plan
  end

  def agent
    payable.agreement.agent
  end

  def other_fees
    payable.gross_premium - payable.net_premium - payable.coop_commission - payable.batches.denied.sum(:premium)
  end
end
