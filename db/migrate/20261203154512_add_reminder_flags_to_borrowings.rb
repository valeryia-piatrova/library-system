class AddReminderFlagsToBorrowings < ActiveRecord::Migration[8.1]
  def change
    add_column :borrowings, :three_day_reminder_sent, :boolean, null: false, default: false
    add_column :borrowings, :due_today_reminder_sent, :boolean, null: false, default: false
  end
end
