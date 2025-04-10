class UserDatatable < AjaxDatatablesRails::ActiveRecord

  def view_columns
    @view_columns ||= {
      id: { source: "User.id", cond: :eq },
      email: { source: "User.email", cond: :like },
    }
  end

  def data
    records.map do |record|
      {
        id: record.id,
        email: record.email,
      }
    end
  end



  def get_raw_records
    #all queries will come in this method
    User.all
  end
end