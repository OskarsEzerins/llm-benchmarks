require 'date'

class App
  attr_reader :books, :people, :rentals

  def initialize
    @books = []
    @people = []
    @rentals = []
  end

  def list_books
    return puts 'No books available' if @books.empty?

    @books.each do |book|
      puts "Title: #{book.title}, Author: #{book.author}"
    end
  end

  def list_people
    return puts 'No one has registered' if @people.empty?

    @people.each do |person|
      puts "[#{person.class}] ID: #{person.id}, Name: #{person.name}, Age: #{person.age}"
    end
  end

  def create_person
    print 'Student(1) or Teacher(2)? '
    choice = gets&.strip

    case choice
    when '1'
      create_student
    when '2'
      create_teacher
    else
      puts 'Invalid selection. Please enter 1 or 2.'
    end
  end

  def create_student
    print 'Name: '
    name = gets&.strip
    return puts 'Invalid name.' if name.nil? || name.empty?

    print 'Age: '
    age = parse_integer(gets)
    return puts 'Invalid age.' if age.nil? || age.negative?

    print 'Parent permission? [Y/N]: '
    permission = gets&.strip&.upcase

    unless %w[Y N].include?(permission)
      return puts 'Invalid parent permission. Please enter Y or N.'
    end

    student = Student.new(age, nil, name, parent_permission: permission == 'Y')
    @people << student
    puts 'Student created successfully.'
    student
  end

  def create_teacher
    print 'Name: '
    name = gets&.strip
    return puts 'Invalid name.' if name.nil? || name.empty?

    print 'Age: '
    age = parse_integer(gets)
    return puts 'Invalid age.' if age.nil? || age.negative?

    print 'Specialization: '
    specialization = gets&.strip
    return puts 'Invalid specialization.' if specialization.nil? || specialization.empty?

    teacher = Teacher.new(age, specialization, name)
    @people << teacher
    puts 'Teacher created successfully.'
    teacher
  end

  def create_book
    print 'Title: '
    title = gets&.strip
    return puts 'Invalid title.' if title.nil? || title.empty?

    print 'Author: '
    author = gets&.strip
    return puts 'Invalid author.' if author.nil? || author.empty?

    book = Book.new(title, author)
    @books << book
    puts 'Book created successfully.'
    book
  end

  def create_rental
    return puts 'No books available' if @books.empty?
    return puts 'No one has registered' if @people.empty?

    puts 'Select a book by number:'
    @books.each_with_index do |book, index|
      puts "#{index}: #{book.title} by #{book.author}"
    end

    book_index = parse_integer(gets)

    puts 'Select a person by number:'
    @people.each_with_index do |person, index|
      puts "#{index}: [#{person.class}] #{person.name}, ID: #{person.id}"
    end

    person_index = parse_integer(gets)

    unless valid_indices?(person_index, book_index)
      return puts 'Invalid book or person index.'
    end

    print 'Date (YYYY-MM-DD, leave blank for today): '
    date = gets&.strip
    date = Date.today if date.nil? || date.empty?

    rental = Rental.new(date, @books[book_index], @people[person_index])
    @rentals << rental
    puts 'Rental created successfully.'
    rental
  end

  def list_rentals
    print 'ID of person: '
    person_id = parse_integer(gets)
    return puts 'Invalid person ID.' if person_id.nil?

    person = @people.find { |individual| individual.id == person_id }
    return puts 'Person not found.' unless person
    return puts 'No rentals found.' if person.rentals.empty?

    puts "Rentals for #{person.name}:"
    person.rentals.each do |rental|
      puts "#{rental.date} - #{rental.book.title} by #{rental.book.author}"
    end
  end

  private

  def parse_integer(input)
    value = input&.strip
    return nil unless value&.match?(/\A[+-]?\d+\z/)

    value.to_i
  end

  def valid_indices?(person_index, book_index)
    person_index.is_a?(Integer) &&
      book_index.is_a?(Integer) &&
      person_index >= 0 &&
      person_index < @people.length &&
      book_index >= 0 &&
      book_index < @books.length
  end
end

class Nameable
  def correct_name
    raise NotImplementedError, "#{self.class} must implement correct_name"
  end
end

class Decorator < Nameable
  attr_reader :nameable

  def initialize(nameable)
    super()
    @nameable = nameable
  end

  def correct_name
    @nameable.correct_name
  end
end

class TrimmerDecorator < Decorator
  def correct_name
    super[0, 10]
  end
end

class CapitalizeDecorator < Decorator
  def correct_name
    super.capitalize
  end
end

class Rental
  attr_reader :date, :book, :person

  def initialize(date, book, person)
    @date = date
    @book = book
    @person = person

    @book.rentals << self
    @person.rentals << self
  end
end

class Book
  attr_accessor :title, :author
  attr_reader :rentals

  def initialize(title, author)
    @title = title
    @author = author
    @rentals = []
  end

  def add_rental(person, date)
    Rental.new(date, self, person)
  end
end

class Classroom
  attr_accessor :label
  attr_reader :students

  def initialize(label)
    @label = label
    @students = []
  end

  def add_student(student)
    student.classroom = self
    student
  end

  def remove_student(student)
    @students.delete(student)
    student.classroom = nil if student.classroom.equal?(self)
    student
  end
end

class Person < Nameable
  attr_reader :id, :name, :age, :rentals, :parent_permission

  @next_id = 1

  def self.generate_id
    id = @next_id
    @next_id += 1
    id
  end

  def initialize(age, name = 'Unknown', parent_permission: true)
    super()
    @id = Person.generate_id
    self.name = name
    self.age = age
    self.parent_permission = parent_permission
    @rentals = []
  end

  def name=(value)
    normalized_name = value.to_s.strip
    @name = normalized_name.empty? ? 'Unknown' : normalized_name
  end

  def age=(value)
    normalized_age = value.to_s.strip
    @age = normalized_age.match?(/\A\+?\d+\z/) ? normalized_age.to_i : 0
  end

  def parent_permission=(value)
    @parent_permission =
      case value
      when true
        true
      when String
        %w[Y YES TRUE].include?(value.strip.upcase)
      else
        false
      end
  end

  def can_use_services?
    of_age? || @parent_permission
  end

  def correct_name
    @name
  end

  def add_rental(book, date)
    Rental.new(date, book, self)
  end

  private

  def of_age?
    @age >= 18
  end
end

class Student < Person
  attr_reader :classroom

  def initialize(age, classroom = nil, name = 'Unknown', parent_permission: true)
    super(age, name, parent_permission: parent_permission)
    @classroom = nil
    self.classroom = classroom
  end

  def play_hooky
    '╰(°▽°)╯'
  end

  def classroom=(room)
    @classroom.students.delete(self) if @classroom && !@classroom.equal?(room)

    @classroom = room

    if room && !room.students.include?(self)
      room.students << self
    end

    @classroom
  end

  def assign_classroom(room)
    self.classroom = room
  end
end

class Teacher < Person
  attr_accessor :specialization

  def initialize(age, specialization, name = 'Unknown')
    super(age, name)
    @specialization = specialization
  end

  def can_use_services?
    true
  end
end