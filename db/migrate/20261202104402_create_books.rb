class CreateBooks < ActiveRecord::Migration[8.1]
  def change
    create_table :books do |t|
      t.integer :serial_number, null: false
      t.string :title, null: false
      t.string :author, null: false
      t.string :status, null: false, default: "available"
      t.timestamps
    end

    add_index :books, :serial_number, unique: true
    add_check_constraint :books, "serial_number BETWEEN 100000 AND 999999", name: "books_serial_number_six_digits"
    add_check_constraint :books, "status IN ('available', 'borrowed')", name: "books_status_valid"
  end
end
