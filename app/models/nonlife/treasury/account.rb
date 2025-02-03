class Nonlife::Treasury::Account < Treasury::Account
  self.table_name = "nonlife_accounts"

  def set_code
    code_initials = case self.account_type
      when "assets" then "A"
      when "liabilities" then "L"
      when "equity" then "M"
      when "income" then "I"
      when "expense" then "E"
      when "statutory_reserve" then "S"
      end
    last_account = Nonlife::Treasury::Account.where(account_type: self.account_type).last
    last_code = last_account.nil? ? 0001 : last_account.code.slice(5..-1).to_i + 1
    self.code = "NL-#{code_initials}-#{sprintf("%04d", last_code)}"
  end
end
