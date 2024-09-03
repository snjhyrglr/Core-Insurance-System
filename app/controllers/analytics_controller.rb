class AnalyticsController < ApplicationController
  def claims 
    start_date = params[:start_date] || 30.days.ago.to_date
    end_date = params[:end_date] || Date.today
    @process_claims = Claims::ProcessClaim.where(date_file: Time.current.beginning_of_year..Time.current.end_of_year)
  end
end
