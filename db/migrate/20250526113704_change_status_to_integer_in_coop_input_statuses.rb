class ChangeStatusToIntegerInCoopInputStatuses < ActiveRecord::Migration[7.0]
  def up
    # Step 1: Rename old string column
    rename_column :coop_input_statuses, :status, :status_string

    # Step 2: Add new integer status column
    add_column :coop_input_statuses, :status, :integer, default: 0, null: false

    # Step 3: Copy data from string to integer
    CoopInputStatus.reset_column_information
    CoopInputStatus.find_each do |record|
      case record.status_string
      when 'saved'
        record.update_column(:status, 1)
      else
        record.update_column(:status, 0) # Default to pending
      end
    end

    # Step 4: Remove old string column
    remove_column :coop_input_statuses, :status_string
  end

  def down
    # Revert to string column if needed
    add_column :coop_input_statuses, :status_string, :string

    CoopInputStatus.reset_column_information
    CoopInputStatus.find_each do |record|
      status_str = case record.status
                   when 1 then 'saved'
                   else 'pending'
                   end
      record.update_column(:status_string, status_str)
    end

    remove_column :coop_input_statuses, :status
    rename_column :coop_input_statuses, :status_string, :status
  end
end
