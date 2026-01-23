class CreateRepositoryRecords < ActiveRecord::Migration[7.1]
  def change
    create_table :repository_records do |t|
      t.string :oai_identifier
      t.string :title
      t.text :creators
      t.text :description
      t.string :publisher
      t.string :language
      t.string :resource_type
      t.date :publication_date
      t.string :rights
      t.string :license
      t.string :resource_url
      t.string :doi
      t.string :funder_name
      t.string :funder_identifier
      t.string :project_identifier
      t.string :project_title
      t.string :set_spec

      t.timestamps
    end

    add_index :repository_records, :oai_identifier, unique: true
    add_index :repository_records, :updated_at
    add_index :repository_records, :set_spec
    add_index :repository_records, :project_identifier
  end
end
