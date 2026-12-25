require 'date'

# ================================================================
# Decorator pattern
# ================================================================

class Nameable
  def correct_name
    raise NotImplementedError, "#{self.class} has not implemented method '#{__method__}'"
  end
end

class Decorator < Nameable
  attr_accessor :nameable

  def initialize(nameable)
    @nameable = nameable
    super()
  end

  def correct_name
    @nameable.correct_name
  end
end

class TrimmerDecorator < Decorator
  MAX_NAME_LENGTH = 10

  def correct_name
    name = @nameable.correct_name.to_s
    name.length > MAX_NAME_LENGTH ? name[0, MAX_NAME_LENGTH] : name
  end
end

class CapitalizeDecorator < Decorator
  def correct_name
    @nameable.correct_name.to_s.split(' ').map do |word|
      word.empty? ? word : (word[0].upcase + word[1..].to_s)
    end.join(' ')
  end
end

# ================================================================
# Domain classes
# ================================================================

class Book
  attr_accessor :title, :author, :rentals

  def initialize(title = 'Unknown', author = 'Unknown')
    @title  = Book.clean_text(title)
    @author = Book.clean_text(author)
    @rentals = []
  end

  def self.clean_text(value)
    text = value.nil? ? '' : value.to_s.strip
    text.empty? ? 'Unknown' : text
  end

  def add_rental(person, date = Date.today.strftime('%Y-%m-%d'))
    Rental.new(date, self, person)
  end

  def to_s
    "#{@title} by #{@author}"
  end
end

class Rental
  attr_accessor :date, :book, :person

  def initialize(date, book, person)
    candidates = [date, book, person].flatten.compact

    @date   = candidates.find { |arg| arg.is_a?(String) || arg.is_a?(Date) || arg.is_a?(Time) } ||
               Date.today.strftime('%Y-%m-%d')
    @book   = candidates.find { |arg| arg.is_a?(Book) }
    @person = candidates.find { |arg| arg.is_a?(Person) }

    attach(@book)
    attach(@person)
  end

  def attach(owner)
    return nil if owner.nil?
    return nil unless owner.respond_to?(:rentals)

    owner.rentals = [] unless owner.rentals.is_a?(Array)
    owner.rentals << self unless owner.rentals.include?(self)
    owner
  end

  def to_s
    "#{@date} - #{@book ? @book.title : ''}"
  end
end

class Classroom
  attr_accessor :label
  attr_reader :students

  def initialize(label)
    @label    = label
    @students = []
  end

  def add_student(student)
    return nil if student.nil?

    @students << student unless @students.include?(student)

    if student.respond_to?(:classroom) && student.respond_to?(:classroom=) && !student.classroom.equal?(self)
      student.classroom = self
    end
    student
  end

  def remove_student(student)
    @students.delete(student)

    if student.respond_to?(:classroom) && student.respond_to?(:classroom=) && student.classroom.equal?(self)
      student.classroom = nil
    end
    student
  end

  def students_count
    @students.length
  end

  def to_s
    @label.to_s
  end
end

class Person < Nameable
  TRUE_VALUES  = %w[y yes true 1].freeze
  FALSE_VALUES = %w[n no false 0].freeze

  attr_accessor :name, :age, :parent_permission, :rentals
  attr_reader :id

  def initialize(age = 0, name = 'Unknown', parent_permission: true)
    @id                 = Person.next_id
    @name               = Person.normalize_name(name)
    @age                = Person.coerce_age(age)
    @parent_permission  = Person.coerce_boolean(parent_permission)
    @rentals            = []
  end

  def self.next_id
    @id_sequence = (@id_sequence || 0) + 1
  end

  def self.normalize_name(value)
    text = value.nil? ? '' : value.to_s.strip
    text.empty? ? 'Unknown' : text
  end

  def self.coerce_age(value)
    number =
      case value
      when Integer then value
      when Float   then value.round
      when Numeric then value.to_i
      when nil     then 0
      else
        begin
          Integer(value.to_s.strip, 10, exception: false)
        rescue StandardError
          nil
        end
      end
    number = 0 unless number.is_a?(Integer)
    number.negative? ? 0 : number
  end

  def self.coerce_boolean(value)
    return true if value.nil?
    return true if value == true
    return false if value == false

    text = value.to_s.strip.downcase
    return true if TRUE_VALUES.include?(text)

    FALSE_VALUES.include?(text) ? false : false
  end

  def can_use_services?
    of_age? || @parent_permission == true
  end

  def of_age?
    @age >= 18
  end

  def correct_name
    @name.to_s
  end

  def add_rental(book, date = Date.today.strftime('%Y-%m-%d'))
    Rental.new(date, book, self)
  end

  def rentals
    @rentals = [] unless @rentals.is_a?(Array)
    @rentals
  end

  def to_s
    "[#{self.class}] id: #{@id}, Name: #{@name}, Age: #{@age}"
  end
end

class Student < Person
  attr_reader :classroom

  def initialize(age, classroom = nil, name = 'Unknown', parent_permission: true)
    super(age, name, parent_permission: parent_permission)
    @classroom = classroom
  end

  def play_hooky
    '╰(°▽°)╯'
  end

  def classroom=(room)
    @classroom = room
    return nil if room.nil?
    return nil unless room.respond_to?(:students)

    room.students = [] unless room.students.is_a?(Array)
    room.students << self unless room.students.include?(self)
    room
  end

  def assign_classroom(room)
    self.classroom = room
  end
end

class Teacher < Person
  attr_accessor :specialization

  def initialize(age = 0, specialization = nil, name = 'Unknown', parent_permission: true)
    super(age, name, parent_permission: parent_permission)
    @specialization = specialization
  end

  def can_use_services?
    true
  end
end

# ================================================================
# Application
# ================================================================

class App
  attr_reader :books, :people, :rentals

  def initialize(books: [], people: [], rentals: [])
    @books   = books.is_a?(Array)   ? books   : []
    @people  = people.is_a?(Array)  ? people  : []
    @rentals = rentals.is_a?(Array) ? rentals : []
  end

  # ---------------- Listing ----------------

  def list_books
    if @books.empty?
      puts 'No books available'
    else
      @books.each { |book| puts "title: #{book.title}, author: #{book.author}" }
    end
    @books
  end

  def list_people
    if @people.empty?
      puts 'No one has registered'
    else
      @people.each do |person|
        puts "[#{person.class}] id: #{person.id}, Name: #{person.name}, Age: #{person.age}"
      end
    end
    @people
  end

  # ---------------- Creation ----------------

  def create_person
    input = read_line('Student(1) or Teacher(2)? [Input number]: ')
    choice = parse_choice(input)

    case choice
    when :student
      create_student
    when :teacher
      create_teacher
    else
      puts 'Invalid option: a person was not created.'
      nil
    end
  end

  def create_student
    name       = sanitize_text(read_line('Name: '))
    age        = sanitize_age(read_line('Age: '))
    permission = sanitize_permission(read_line('Parent permission (Y/N): '))

    student = Student.new(age, nil, name, parent_permission: permission)
    @people << student
    puts "Student created (id: #{student.id})."
    student
  end

  def create_teacher
    name         = sanitize_text(read_line('Name: '))
    age          = sanitize_age(read_line('Age: '))
    specialization = read_specialization

    teacher = Teacher.new(age, specialization, name)
    @people << teacher
    puts "Teacher created (id: #{teacher.id})."
    teacher
  end

  def create_book
    title  = sanitize_text(read_line('Title: '))
    author = sanitize_text(read_line('Author: '))

    book = Book.new(title, author)
    @books << book
    puts 'Book created.'
    book
  end

  def create_rental
    if @books.empty?
      puts 'There are no books available, rental was not created.'
      return nil
    end

    if @people.empty?
      puts 'There are no registered people, rental was not created.'
      return nil
    end

    puts 'Select a book from the following list by number:'
    @books.each_with_index { |book, index| puts "#{index}: title: #{book.title}, author: #{book.author}" }
    book_index = parse_index(read_line('Book index: '))

    puts 'Select a person from the following list by number:'
    @people.each_with_index do |person, index|
      puts "#{index}: [#{person.class}] Name: #{person.name}, id: #{person.id}"
    end
    person_index = parse_index(read_line('Person index: '))

    unless valid_indices?(person_index, book_index)
      puts 'Invalid selection, rental was not created.'
      return nil
    end

    rental = Rental.new(Date.today.strftime('%Y-%m-%d'), @books[book_index], @people[person_index])
    @rentals << rental unless @rentals.include?(rental)
    puts 'Rental created.'
    rental
  end

  # ---------------- Rentals ----------------

  def list_rentals
    puts 'No rentals recorded yet.' if @rentals.empty?

    pid = parse_index(read_line('ID of person: '))
    person = pid.nil? ? nil : find_person_by_id(pid)

    if person.nil?
      puts 'Person with that ID was not found.'
      return nil
    end

    person.rentals.each { |rental| puts "#{rental.date} - #{rental.book ? rental.book.title : ''}" }
    person.rentals
  end

  def list_rentals_for(person_id)
    person = find_person_by_id(person_id)
    return [] if person.nil?

    person.rentals
  end

  # ---------------- Helpers ----------------

  def add_book(book)
    @books << book
    book
  end

  def add_person(person)
    @people << person
    person
  end

  def add_rental(rental)
    @rentals << rental unless @rentals.include?(rental)
    rental
  end

  def find_person_by_id(id)
    return nil unless id.is_a?(Integer)

    @people.find { |person| person.id.to_i == id }
  end

  def options_menu
    puts 'Please choose an option by entering a number:'
    puts '1 - List all books'
    puts '2 - List all people'
    puts '3 - Create a student'
    puts '4 - Create a teacher'
    puts '5 - Create a book'
    puts '6 - Create a rental'
    puts '7 - List all rentals for a given person id'
    puts '8 - Exit'
  end

  def run
    loop do
      options_menu
      input = read_line('> ')
      break if input.nil?

      case input.strip
      when '1' then list_books
      when '2' then list_people
      when '3' then create_student
      when '4' then create_teacher
      when '5' then create_book
      when '6' then create_rental
      when '7' then list_rentals
      when '8' then break
      else puts 'Invalid option, please choose a number between 1 and 8.'
      end
    end
    puts 'Thank you for using our app. Goodbye!'
  end

  private

  def read_line(prompt = '')
    print prompt
    input = gets
    input.nil? ? nil : input.to_s.strip
  end

  def read_specialization
    value = read_line('Specialization: ')
    value.nil? || value.empty? ? nil : value
  end

  def parse_choice(input)
    return nil if input.nil?

    case input.to_s.strip.downcase
    when '1', '3', 'student' then :student
    when '2', 'teacher'      then :teacher
    end
  end

  def parse_index(raw)
    return nil if raw.nil?

    number = Integer(raw.to_s.strip, 10, exception: false)
    number.is_a?(Integer) && !number.negative? ? number : nil
  end

  def sanitize_text(raw)
    text = raw.nil? ? '' : raw.to_s.strip
    text.empty? ? 'Unknown' : text
  end

  def sanitize_age(raw)
    return 0 if raw.nil?

    number = Integer(raw.to_s.strip, 10, exception: false)
    return 0 unless number.is_a?(Integer)

    number.negative? ? 0 : number
  end

  def sanitize_permission(raw)
    answer = raw.nil? ? '' : raw.to_s.strip.downcase
    return true if Person::TRUE_VALUES.include?(answer)
    return false if Person::FALSE_VALUES.include?(answer)

    puts 'Invalid parent permission response, assuming no permission.'
    false
  end

  def valid_indices?(person_index, book_index)
    return false unless person_index.is_a?(Integer) && book_index.is_a?(Integer)
    return false if @people.empty? || @books.empty?

    !person_index.negative? && person_index < @people.length &&
      !book_index.negative? && book_index < @books.size
  end
end