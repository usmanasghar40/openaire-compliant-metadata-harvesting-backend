# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[7.1].define(version: 2026_01_23_104829) do
  create_table "repository_records", force: :cascade do |t|
    t.string "oai_identifier"
    t.string "title"
    t.text "creators"
    t.text "description"
    t.string "publisher"
    t.string "language"
    t.string "resource_type"
    t.date "publication_date"
    t.string "rights"
    t.string "license"
    t.string "resource_url"
    t.string "doi"
    t.string "funder_name"
    t.string "funder_identifier"
    t.string "project_identifier"
    t.string "project_title"
    t.string "set_spec"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["oai_identifier"], name: "index_repository_records_on_oai_identifier", unique: true
    t.index ["project_identifier"], name: "index_repository_records_on_project_identifier"
    t.index ["set_spec"], name: "index_repository_records_on_set_spec"
    t.index ["updated_at"], name: "index_repository_records_on_updated_at"
  end

end
