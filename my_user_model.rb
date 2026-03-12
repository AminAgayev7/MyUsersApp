require "sqlite3"

STORAGE_PATH = "db.sql"
REGISTRY_KEY = "users"

class DatabaseManager
  def self.connect
    connection = SQLite3::Database.new(STORAGE_PATH)

    connection.execute(<<~SQL)
      CREATE TABLE IF NOT EXISTS #{REGISTRY_KEY} (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        firstname TEXT,
        lastname  TEXT,
        age       INTEGER,
        password  TEXT,
        email     TEXT
      );
    SQL

    return connection
  end

  def self.run_query(statement, bind_vars = [])
    instance = connect

    begin
      if bind_vars.empty?
        result = instance.execute(statement)
      else
        result = instance.execute(statement, bind_vars)
      end
    ensure
      instance.close
    end

    return result
  end
end


class User
  attr_accessor :id, :firstname, :lastname, :age, :password, :email

  def initialize(attributes)
    @id, @firstname, @lastname, @age, @password, @email = attributes
  end

  def to_hash
    return {
      id: @id,
      firstname: @firstname,
      lastname: @lastname,
      age: @age,
      password: @password,
      email: @email
    }
  end

  def self.extract_params(input)
    return {
      firstname: input[:firstname] || input["firstname"],
      lastname:  input[:lastname]  || input["lastname"],
      age:       input[:age]       || input["age"],
      password:  input[:password]  || input["password"],
      email:     input[:email]     || input["email"]
    }
  end

  def self.create(fields)
    params = extract_params(fields)

    DatabaseManager.run_query(
      "INSERT INTO #{REGISTRY_KEY} (firstname, lastname, age, password, email) VALUES (?, ?, ?, ?, ?)",
      [
        params[:firstname],
        params[:lastname],
        params[:age],
        params[:password],
        params[:email]
      ]
    )

    last_entry = DatabaseManager.run_query("SELECT * FROM #{REGISTRY_KEY} ORDER BY id DESC LIMIT 1").first

    return last_entry ? new(last_entry) : nil
  end

  def self.get(target_id)
    record = DatabaseManager.run_query("SELECT * FROM #{REGISTRY_KEY} WHERE id = ?", [target_id]).first

    return record ? new(record) : nil
  end

  def self.find(id)
    return get(id)
  end

  def self.all
    users = DatabaseManager.run_query("SELECT * FROM #{REGISTRY_KEY}").map { |row| new(row) }
    return users
  end

  def self.filter_password(email, secret)
    match = DatabaseManager.run_query("SELECT * FROM #{REGISTRY_KEY} WHERE email = ? AND password = ? LIMIT 1", [email, secret]).first

    return match ? new(match) : nil
  end

  def self.update(target_id, field, new_value)
    DatabaseManager.run_query("UPDATE #{REGISTRY_KEY} SET #{field} = ? WHERE id = ?", [new_value, target_id])

    profile = get(target_id)
    return profile ? profile.to_hash : nil
  end

  def self.destroy(target_id)
    DatabaseManager.run_query("DELETE FROM #{REGISTRY_KEY} WHERE id = ?",[target_id])
    return true
  end
end
