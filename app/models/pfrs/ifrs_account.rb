class Pfrs::IfrsAccount < ApplicationRecord
    validates :name, :account_type, presence: :true

    enum account_types: {
        assets: 0,
        liabilities: 1,
        equity: 2,
        income: 3,
        expense: 4
    }

    def to_s 
        name
    end
end
