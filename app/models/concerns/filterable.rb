module Filterable
  extend ActiveSupport::Concern

    included do
      scope :within_date_voucher, -> (date_from, date_to) {
        date_range = date_from&.to_date&.beginning_of_day..date_to&.to_date&.end_of_day
        where(date_voucher: date_range)
      }

      scope :by_employee, -> (employee) { where(employee: employee) }
    end
end
