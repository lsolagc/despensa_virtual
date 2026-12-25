class CreatePushSubscriptions < ActiveRecord::Migration[8.1]
  def change
    create_table :push_subscriptions do |t|
      t.string :endpoint, null: false, index: { unique: true }
      t.string :p256dh_key, null: false
      t.string :auth_key, null: false

      t.timestamps
    end
  end
end
