module Accounting::Filterable
  extend ActiveSupport::Concern

  included do
    private
    def filtered_and_paginated_vouchers(employee)
      @vouchers = @q.result.order(date_voucher: :desc).includes(:payable)
      filter_checks(employee)
      @pagy, @vouchers = pagy(@vouchers, items: 20)
    end

    def filter_checks(employee)
      filter_by_date_range if params[:date_from].present? && params[:date_to].present?
      filter_by_status if params[:status].present?
      filter_by_branch(employee) unless employee.user.head?
    end

    def filter_by_status
      @vouchers = @vouchers.where(status: params[:status])
    end

    def filter_by_date_range
      @vouchers = @vouchers.where(date_voucher: date_range).order(created_at: :desc)
    end

    def filter_by_branch(employee)
      @vouchers = @vouchers.where(branch: employee.branch)
    end

    def date_range
      params[:date_from].to_date.beginning_of_day..params[:date_to].to_date.end_of_day
    end
  end

end
