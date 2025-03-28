class AddCreatorEditorToBatches < ActiveRecord::Migration[7.0]
  def change
    add_reference :loan_insurance_batches, :creator, polymorphic: true# foreign_key: true
    add_reference :loan_insurance_batches, :editor, polymorphic: true# foreign_key: true
    add_reference :batches, :creator, polymorphic: true# foreign_key: true
    add_reference :batches, :editor, polymorphic: true# foreign_key: true
  end
end
