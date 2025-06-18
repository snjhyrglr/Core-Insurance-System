class Payee < ApplicationRecord
  validates_presence_of :payee_type
  validates_presence_of :cooperative_id, if: :cooperative?
  validates :name, presence: true, uniqueness: true

  after_commit :reindex_cashier_entries

  belongs_to :cooperative, optional: true

  has_many :cashier_entries, as: :entriable, class_name: 'Treasury::CashierEntry'

  scope :without_coop, -> { where(cooperative_id: nil) }

  enum payee_type: { cooperative: 0, individual: 1, others: 2}

  def to_s
    name
  end

  def get_address
    address
  end

  private

  def self.ransackable_attributes(auth_object = nil)
    ['name']
  end

  def reindex_cashier_entries
    cashier_entries.find_each(&:reindex!)
  end
end
