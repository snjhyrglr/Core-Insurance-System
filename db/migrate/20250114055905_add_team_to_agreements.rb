class AddTeamToAgreements < ActiveRecord::Migration[7.0]
  def change
    # add_reference :agreements, :team, foreign_key: true
    # add_reference :agreements, :creator, foreign_key: {to_table: :users}
    # add_reference :agreements, :editor, foreign_key: {to_table: :users}
  end
end
