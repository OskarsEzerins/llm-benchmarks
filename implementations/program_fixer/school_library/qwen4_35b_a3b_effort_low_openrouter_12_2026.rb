# frozen_string_literal: true

require 'date'

# ---------- Helpers ----------
module InputHelpers
  module_function

  def to_int(value, default: 0)
    return default if value.nil?
    return value.to_i if value.is_a?(Integer)
    return value if value.is_a?(Float)

    str = value.to_s.strip
    return default unless str.match?(/\A-?\d+\z/)

    str.to_i
  rescue StandardError
    default
  end

  def normalize_age(value)
    age = to_int(value, default: 0)
    age.negative? ? 0 : age
  end

  def normalize_name(value)
    return 'Unknown' if value.nil?

    name = value.to_s.strip
    name.empty? ? 'Unknown' : name
  end

  def to_bool(value)
    return value if value == true || value == false
    return false if value.nil?

    %w[y yes true 1 yep].include?(value.to_s.strip.downcase)
  end

  def normalize_string(value)
    value.nil? ? '' : value.to_s
  end

  def normalize_date(value)
    return Date.today.to_s if value.nil?
    return value if value.is_a?(String)
    return value.strftime('%Y-%m-%d') if value.respond_to?(:strftime)

    value.to_s
  end
end

# ---------- Decorator Pattern ----------
class Nameable
  # Abstract method - subclasses must implement it.
  def correct_name
    nil
  end
end

class Decorator < Nameable
  include InputHelpers

  attr_accessor :nameable

  def initialize(nameable)
    @nameable = nameable.is_a?(Nameable) ? nameable : Nameable.new
    super()
  end

  def correct_name
    result = @nameable.respond_to?(:correct_name) ? @nameable.correct_name : nil
    normalize_string(result)
  end
end

class TrimmerDecorator < Decorator
  MAX_LENGTH = 10

  def correct_name
    name = super
    name.length > MAX_LENGTH ? name[0, MAX_LENGTH] : name
  end
end

class CapitalizeDecorator < Decorator
  def correct_name
    super.split(' ').map { |word| word.empty? ? word : word[0].upcase + word[1..] }.join(' ')
  end
end

# ---------- Models ----------
class Rental
  include InputHelpers

  attr_accessor :date, :book, :person

  def initialize(date, book, person)
    @date   = normalize_date(date)
    @book   = book
    @person = person

    @book.rentals << self if @book.respond_to?(:rentals) && !@book.rentals.include?(self)
    @person.rentals << self if @person.respond_to?(:rentals) && !@person.rentals.include?(self)
  end
end

class Book
  include InputHelpers

  attr_reader :title, :author
  attr_accessor :rentals

  def initialize(title = nil, author = nil, rentals = [])
    @title   = normalize_string(title)
    @author  = normalize_string(author)
    @rentals = rentals.is_a?(Array) ? rentals : []
  end

  def add_rental(person, date)
    Rental.new(date, self, person)
  end
end

class Classroom
  include InputHelpers

  attr_reader :label, :students

  def initialize(label)
    @label    = normalize_string(label)
    @students = []
  end

  def add_student(student)
    return unless student
    return unless student.is_a?(Student) || student.respond_to?(:classroom=)

    @students << student unless @students.include?(student)
    student.classroom = self if student.respond_to?(:classroom=)
    student
  end
end

class Person < Nameable
  include InputHelpers

  ID_MUTEX = Mutex.new
  LAST_ID  = 0

  attr_reader :id
  attr_accessor :name, :age, :rentals

  def initialize(name = 'Unknown', age = 0, parent_permission: true)
    @id       = next_id
    @name     = normalize_name(name)
    @age      = normalize_age(age)
    @parent_permission = to_bool(parent_permission)
    @rentals  = []
    super()
  end

  def self.next_id
    ID_MUTEX.synchronize do
      Object.const_set(:LAST_ID, const_get(:LAST_ID) + 1)
    end
  end

  def parent_permission
    @parent_permission
  end

  def parent_permission=(value)
    @parent_permission = to_bool(value)
  end

  def can_use_services?
    of_age? || parent_permission ? true : false
  end

  def correct_name
    normalize_string(@name)
  end

  def add_rental(book, date)
    Rental.new(date, book, self)
  end

  protected

  def of_age?
    normalize_age(@age) >= 18
  end

  private

  def next_id
    self.class.next_id
  end
end

class Student < Person
  attr_reader :classroom

  def initialize(age = 0, classroom = nil, name = 'Unknown', parent_permission: true)
    super(normalize_name(name), normalize_age(age), parent_permission: parent_permission)
    @classroom = nil
    assign_classroom(classroom) if classroom
  end

  def play_hooky
    '¯\(ツ)/¯'
  end

  def assign_classroom(room)
    return @classroom unless room.is_a?(Classroom)

    @classroom = room
    room.add_student(self)
    @classroom
  end

  def classroom=(room)
    assign_classroom(room)
  end
end

class Teacher < Person
  attr_accessor :specialization

  # Preferred order: (age, specialization, name)
  def initialize(age_or_name = 0, specialization = nil, name = 'Unknown')
    if age_or_name.is_a?(String) && (specialization.is_a?(Numeric) || specialization.nil?) &&
       (name.is_a?(Numeric) || name.to_s.match?(/\A\d+\z/))
      # Tolerate legacy order (name, specialization, age)
      age          = InputHelpers.normalize_age(specialization)
      specialization = InputHelpers.normalize_string(name)
      name         = age_or_name
    else
      age          = InputHelpers.normalize_age(age_or_name)
      specialization = InputHelpers.normalize_string(specialization)
      name         = InputHelpers.normalize_name(name)
    end

    super(name, age)
    @specialization = specialization
  end

  def can_use_services?
    true
  end
end

# ---------- Application ----------
class App
  include InputHelpers

  attr_reader :books, :people, :rentals

  def initialize
    @books   = []
    @people  = []
    @rentals = []
  end

  # ----- Listing -----
  def list_books
    puts 'No books available' if @books.empty?
    @books.each { |bk| puts "Title: #{bk.title}, Author: #{bk.author}" }
    @books
  end

  def list_people
    puts 'No one has registered' if @people.empty?
    @people.each do |human|
      puts "[#{human.class}] Id: #{human.id}, Name: #{human.name}, Age: #{human.age}"
    end
    @people
  end

  def list_rentals(person_id = nil)
    target = person_id.nil? ? prompt_person_id : person_id

    if target.nil?
      puts 'Please provide a valid person id.'
      return []
    end

    person = find_person(target)
    if person.nil?
      puts "No person found with id: #{target}"
      return []
    end

    if person.rentals.nil? || person.rentals.empty?
      puts 'This person has no rentals.'
      return []
    end

    puts "Rentals for #{person.name}:"
    person.rentals.each { |r| puts "#{r.date} - #{r.book.title}" }
    person.rentals
  end

  # ----- Creating -----
  def create_person(choice = nil)
    selection = choice.nil? ? read_selection : choice.to_s.strip

    case selection
    when '1', '3' then create_student
    when '2'      then create_teacher
    else
      puts "Invalid selection: '#{selection}'. Please enter 1 for student or 2 for teacher."
      nil
    end
  end

  def create_student(attributes = {})
    attrs = symbolize(attributes)
    name  = attrs.key?(:name) ? attrs[:name] : ask('Name: ')
    age   = attrs.key?(:age) ? attrs[:age] : ask('Age: ')
    perm  = attrs.key?(:parent_permission) ? attrs[:parent_permission] : ask('Parent permission? [Y/N]: ')

    parsed_age  = InputHelpers.normalize_age(age)
    parsed_perm = attrs.key?(:parent_permission) ? InputHelpers.to_bool(perm) : parse_permission(perm)

    unless attrs.key?(:age) && age.to_s.strip.match?(/\A-?\d+\z/)
      puts 'Invalid age, using default age.'
    end

    unless attrs.key?(:parent_permission) && ['Y', 'N'].include?(perm.to_s.strip.upcase)
      puts 'Invalid or missing permission response, defaulting to false.' unless attrs.key?(:parent_permission)
    end

    student = Student.new(parsed_age, attrs[:classroom], InputHelpers.normalize_name(name),
                          parent_permission: parsed_perm)
    @people << student
    student
  end

  def create_teacher(attributes = {})
    attrs = symbolize(attributes)
    name = attrs.key?(:name) ? attrs[:name] : ask('Name: ')
    age  = attrs.key?(:age) ? attrs[:age] : ask('Age: ')
    spec = attrs.fetch(:specialization, nil) || ask('Specialization: ')

    unless attrs.key?(:age) && age.to_s.strip.match?(/\A-?\d+\z/)
      puts 'Invalid age, using default age.'
    end

    teacher = Teacher.new(InputHelpers.normalize_age(age), InputHelpers.normalize_string(spec),
                          InputHelpers.normalize_name(name))
    @people << teacher
    teacher
  end

  def create_book(attributes = {})
    attrs = symbolize(attributes)
    title = attrs.key?(:title) ? attrs[:title] : ask('Title: ')
    author = attrs.key?(:author) ? attrs[:author] : ask('Author: ')

    if InputHelpers.normalize_string(title).empty?
      puts 'Title cannot be empty.'
      return nil
    end

    book = Book.new(InputHelpers.normalize_string(title), InputHelpers.normalize_string(author))
    @books << book
    book
  end

  def create_rental(attributes = {})
    attrs = symbolize(attributes)

    unless attrs[:date] && attrs[:book] && attrs[:person]
      unless choose_book_and_person
        return nil
      end
    end

    book   = attrs[:book]
    person = attrs[:person]
    date   = attrs[:date] || Date.today.to_s

    unless book.is_a?(Book) && person.is_a?(Person)
      puts 'Invalid book or person selected.'
      return nil
    end

    rental = Rental.new(InputHelpers.normalize_date(date), book, person)
    @rentals << rental
    rental
  end

  def add_book(book)
    @books << book if book.is_a?(Book) && !@books.include?(book)
    book
  end

  def add_person(person)
    @people << person if person.is_a?(Person) && !@people.include?(person)
    person
  end

  def find_person(id)
    key = id.is_a?(Integer) ? id : InputHelpers.to_int(id, default: -1)
    @people.find { |person| person.id == key }
  end

  def options
    puts
    puts '1 - Create book'
    puts '2 - Create person'
    puts '3 - Create rental'
    puts '4 - List books'
    puts '5 - List people'
    puts '6 - List rentals'
    puts '7 - Exit'
  end

  def run(input = $stdin)
    loop do
      options
      print 'Choice: '
      line = input.gets
      break if line.nil?

      choice = line.to_s.strip
      case choice
      when '1' then create_book
      when '2' then create_person
      when '3' then create_rental
      when '4' then list_books
      when '5' then list_people
      when '6' then list_rentals
      when '7' then break
      else puts "Invalid option: '#{choice}'"
      end
    end
  end

  private

  def symbolize(hash)
    return {} if hash.nil?

    hash.each_with_object({}) { |(k, v), acc| acc[k.to_sym] = v }
  end

  def ask(prompt)
    print prompt
    read_line
  end

  def read_line
    data = $stdin.gets
    return '' if data.nil?

    data.chomp
  end

  def read_selection
    print 'Do you want to create a student (1) or a teacher (2)? [Input number]: '
    read_line
  end

  def parse_permission(response)
    answer = response.to_s.strip.upcase
    return true if answer == 'Y'
    return false if answer == 'N'

    puts "Invalid permission response: '#{response}'. Valid answers are Y or N."
    false
  end

  def choose_book_and_person
    return false if @books.empty?

    puts 'Select a book:'
    @books.each_with_index { |b, i| puts "#{i}: #{b.title}" }
    book_index = read_line.to_s.strip
    return false unless book_index.match?(/\A\d+\z/)

    bi = book_index.to_i
    return false unless bi.between?(0, @books.length - 1)

    return false if @people.empty?

    puts 'Select a person:'
    @people.each_with_index { |p, i| puts "#{i}: [#{p.class}] #{p.name}" }
    person_index = read_line.to_s.strip
    return false unless person_index.match?(/\A\d+\z/)

    pi = person_index.to_i
    return false unless pi.between?(0, @people.length - 1)

    @pending_rental_attrs = { book: @books[bi], person: @people[pi] }
    true
  end

  def valid_indices?(person_index, book_index)
    return false unless person_index.is_a?(Integer) && book_index.is_a?(Integer)
    return false unless person_index.nonzero? || person_index.zero?

    person_index >= 0 && person_index < @people.length &&
      book_index >= 0 && book_index < @books.size
  end

  def prompt_person_id
    print 'ID of person: '
    line = read_line.to_s.strip
    return nil unless line.match?(/\A-?\d+\z/)

    line.to_i
  end
end