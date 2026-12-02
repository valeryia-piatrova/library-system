class CreateReaders < ActiveRecord::Migration[8.1]
  def change
    create_table :readers do |t|
      t.integer :card_number, null: false
      t.string :name, null: false
      t.string :email, null: false
      t.timestamps
    end

    add_index :readers, :card_number, unique: true
    add_index :readers, "lower(email)", unique: true, name: "index_readers_on_lower_email"
    add_check_constraint :readers, "card_number BETWEEN 100000 AND 999999", name: "readers_card_number_six_digits"
  end
end
