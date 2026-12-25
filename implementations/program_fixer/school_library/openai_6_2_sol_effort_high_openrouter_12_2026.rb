require 'date'

class Nameable
  def correct_name
    raise NotImplementedError, 'Subclasses must implement correct_name'
  end
end

class Decorator < Nameable
  def initialize(nameable)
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

    book.rentals << self
    person.rentals << self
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
end

class Person < Nameable
  @@next_id = 0

  attr_reader :id, :name, :age, :parent_permission, :rentals

  def initialize(age = 0, name = 'Unknown', parent_permission: true)
    @id = (@@next_id += 1)
    self.name = name
    self.age = age
    @parent_permission = parent_permission == true
    @rentals = []
  end

  def name=(value)
    value = value.to_s.strip
    @name = value.empty? ? 'Unknown' : value
  end

  def age=(value)
    value = Integer(value, 10, exception: false) if value.is_a?(String)
    @age = value.is_a?(Integer) && value >= 0 ? value : 0
  end

  def can_use_services?
    of_age? || parent_permission
  end

  def correct_name
    name
  end

  def add_rental(book, date)
    Rental.new(date, book, self)
  end

  private

  def of_age?
    age >= 18
  end
end

class Student < Person
  attr_reader :classroom

  def initialize(age, classroom = nil, name = 'Unknown', parent_permission: true)
    super(age, name, parent_permission: parent_permission)
    self.classroom = classroom
  end

  def play_hooky
    '╰(°▽°)╯'
  end

  def classroom=(room)
    @classroom.students.delete(self) if @classroom && !@classroom.equal?(room)
    @classroom = room
    room.students << self if room && !room.students.include?(self)
    room
  end

  alias_method :assign_classroom, :classroom=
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

class App
  attr_reader :books, :people

  def initialize
    @books = []
    @people = []
  end

  def list_books
    puts 'No books available' if @books.empty?
    @books.each do |book|
      puts "title: #{book.title}, author: #{book.author}"
    end
  end

  def list_people
    puts 'No one has registered' if @people.empty?
    @people.each do |person|
      puts "[#{person.class}] id: #{person.id}, Name: #{person.name}, Age: #{person.age}"
    end
  end

  def create_person
    print 'Student(1) or Teacher(2)? '
    case gets&.strip
    when '1'
      create_student
    when '2'
      create_teacher
    else
      puts 'Invalid selection. Enter 1 for Student or 2 for Teacher.'
    end
  end

  def create_student
    print 'Name: '
    name = gets&.strip
    age = read_age
    return if age.nil?

    print 'Parent permission? (Y/N): '
    permission = gets&.strip&.upcase
    unless %w[Y N].include?(permission)
      puts 'Invalid parent permission. Enter Y or N.'
      return
    end

    student = Student.new(age, nil, name, parent_permission: permission == 'Y')
    @people << student
    student
  end

  def create_teacher
    print 'Name: '
    name = gets&.strip
    age = read_age
    return if age.nil?

    print 'Specialization: '
    specialization = gets&.strip
    return if specialization.nil?

    teacher = Teacher.new(age, specialization, name)
    @people << teacher
    teacher
  end

  def create_book
    print 'Title: '
    title = gets&.strip
    print 'Author: '
    author = gets&.strip
    if title.to_s.empty? || author.to_s.empty?
      puts 'A title and author are required.'
      return
    end

    book = Book.new(title, author)
    @books << book
    book
  end

  def create_rental(date = Date.today)
    if @books.empty? || @people.empty?
      puts 'At least one book and one person are required to create a rental.'
      return
    end

    puts 'Select a book'
    @books.each_with_index { |book, index| puts "#{index}: #{book.title}" }
    book_index = parse_integer(gets)

    puts 'Select person'
    @people.each_with_index { |person, index| puts "#{index}: #{person.name}" }
    person_index = parse_integer(gets)

    unless valid_indices?(person_index, book_index)
      puts 'Invalid book or person selection.'
      return
    end

    person = @people[person_index]
    unless person.can_use_services?
      puts 'This person does not have permission to use library services.'
      return
    end

    Rental.new(date, @books[book_index], person)
  end

  def list_rentals(person_id = nil)
    if person_id.nil?
      print 'ID of person: '
      person_id = gets
    end

    id = parse_integer(person_id)
    person = @people.find { |entry| entry.id == id }
    unless person
      puts 'No person found with that ID.'
      return
    end

    puts 'No rentals found for this person.' if person.rentals.empty?
    person.rentals.each { |rental| puts "#{rental.date} - #{rental.book.title}" }
  end

  private

  def read_age
    print 'Age: '
    age = parse_integer(gets)
    return age if age && age >= 0

    puts 'Invalid age. Enter a non-negative integer.'
    nil
  end

  def parse_integer(value)
    return value if value.is_a?(Integer)
    return unless value.is_a?(String)

    value = value.strip
    value.to_i if value.match?(/\A[+-]?[0-9]+\z/)
  end

  def valid_indices?(person_index, book_index)
    person_index.is_a?(Integer) && person_index.between?(0, @people.length - 1) &&
      book_index.is_a?(Integer) && book_index.between?(0, @books.length - 1)
  end
end