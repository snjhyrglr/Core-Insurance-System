class Agents::CollectionReceiptsController < ApplicationController
  def index
    @agent = current_user.userable
    @agreements = @agent.agreements
    @collection_receipts = Treasury::CashierEntry.total_life_collection_receipts(@agreements)
  end

  def for_receipts 
    @agent = current_user.userable
    @agreements = @agent.agreements
    @collection_receipts = Treasury::CashierEntry.total_life_collection_receipts_pending(@agreements)
  end

end
