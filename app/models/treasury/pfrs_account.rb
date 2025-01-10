class Treasury::PfrsAccount < Treasury::Account
  self.table_name = "treasury_pfrs_accounts"

  has_many :linked_accounts, class_name: "LinkedPfrsAccount", dependent: :destroy
  has_many :accounts, class_name: "Treasury::Account", through: :linked_accounts

  def set_code
    code_initials = case self.account_type
                      when "assets" then 'A'
                      when "liabilities" then 'L'
                      when "equity" then 'M'
                      when "income" then 'I'
                      when "expense" then 'E'
                      when "statutory_reserve" then 'S'
                    end

    last_account = Treasury::PfrsAccount.where(account_type: self.account_type).where.not(code: nil).last
    last_code = last_account.nil? ? 0001 : last_account.code.slice(9..-1).to_i + 1
    self.code = "#{code_initials}-PFRS17-#{sprintf("%04d", last_code)}"
    self.save!
  end
end
