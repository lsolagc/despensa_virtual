class CreateSettings < ActiveRecord::Migration[8.1]
  def change
    # One row: the household's settings (there is one user, see ADR 0001).
    create_table :settings do |t|
      t.integer :expiry_warning_window, null: false, default: 14

      t.timestamps
    end
  end
end
