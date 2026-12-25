require 'date'

class App
  attr_reader :books, :people

  def initialize
    @books = []
    @people = []
  end

  def list_books
    if @books.empty?
      puts 'No books available'
      return
    end

    @books.each do |book|
      puts "Title: #{book.title}, Author: #{book.author}"
    end
  end

  def list_people
    if @people.empty?
      puts 'No one has registered'
      return
    end

    @people.each do |person|
      puts "[#{person.class}] Name: #{person.name}, ID: #{person.id}, Age: #{person.age}"
    end
  end

  def create_person
    print 'Do you want to create a new teacher (1) or a new student (2)? '
    choice = read_line.strip

    case choice
    when '1'
      create_teacher
    when '2', '3'
      create_student
    else
      puts 'Invalid selection'
      nil
    end
  end

  def create_student
    print 'Name: '
    name = read_value

    print 'Age: '
    age = parse_integer(read_line)
    if age.nil? || age.negative?
      puts 'Invalid age'
      return nil
    end

    print 'Parent permission? [Y/N]: '
    permission = parse_permission(read_line)

    student = Student.new(age, nil, name, parent_permission: permission)
    @people << student
    student
  end

  def create_teacher
    print 'Name: '
    name = read_value

    print 'Age: '
    age = parse_integer(read_line)
    if age.nil? || age.negative?
      puts 'Invalid age'
      return nil
    end

    print 'Specialization: '
    specialization = read_value

    teacher = Teacher.new(age, specialization, name)
    @people << teacher
    teacher
  end

  def create_book
    print 'Title: '
    title = read_value
    print 'Author: '
    author = read_value

    book = Book.new(title, author)
    @books << book
    book
  end

  def create_rental
    if @books.empty? || @people.empty?
      puts 'No books or people available'
      return nil
    end

    puts 'Select a book'
    @books.each_with_index { |book, index| puts "#{index}: #{book.title}" }
    book_index = parse_integer(read_line)

    puts 'Select person'
    @people.each_with_index { |person, index| puts "#{index}: #{person.name}" }
    person_index = parse_integer(read_line)

    unless valid_indices?(person_index, book_index)
      puts 'Invalid selection'
      return nil
    end

    Rental.new(Date.today, @books[book_index], @people[person_index])
  end

  def list_rentals
    print 'ID of person: '
    person_id = parse_integer(read_line)
    person = if person_id.nil?
               nil
             else
               @people.find { |candidate| candidate.id == person_id }
             end

    if person.nil?
      puts 'Person not found'
      return nil
    end

    puts 'No rentals found' if person.rentals.empty?
    person.rentals.each do |rental|
      puts "#{rental.date} - #{rental.book.title}"
    end
  end

  private

  def valid_indices?(person_index, book_index)
    return false unless person_index.is_a?(Integer) && book_index.is_a?(Integer)

    person_index >= 0 && person_index < @people.length &&
      book_index >= 0 && book_index < @books.length
  end

  def read_line
    input = gets
    input.nil? ? '' : input.to_s.chomp
  end

  def read_value
    value = read_line.strip
    value.empty? ? 'Unknown' : value
  end

  def parse_integer(value)
    Integer(value.to_s.strip, 10)
  rescue ArgumentError, TypeError
    nil
  end

  def parse_permission(value)
    case value.to_s.strip.downcase
    when 'y', 'yes'
      true
    when 'n', 'no'
      false
    else
      puts 'Invalid parent permission response; defaulting to false'
      false
    end
  end
end

class Nameable
  def correct_name
    raise NotImplementedError, "#{self.class} must implement #correct_name"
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
    super.to_s[0, 10]
  end
end

class CapitalizeDecorator < Decorator
  def correct_name
    super.to_s.capitalize
  end
end

class Rental
  attr_accessor :date, :book, :person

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
    @students << student unless @students.include?(student)
    student.classroom = self
    student
  end
end

class Person < Nameable
  attr_reader :id, :name, :age, :rentals, :parent_permission

  def initialize(age = 0, name = 'Unknown', parent_permission: true)
    @id = Random.rand(1..1000)
    @rentals = []
    self.name = name
    self.age = age
    self.parent_permission = parent_permission
  end

  def id=(value)
    @id = Integer(value.to_s.strip, 10)
  rescue ArgumentError, TypeError
    @id = Random.rand(1..1000)
  end

  def name=(value)
    @name = normalize_name(value)
  end

  def age=(value)
    @age = normalize_age(value)
  end

  def parent_permission=(value)
    @parent_permission = normalize_permission(value)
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

  def normalize_name(value)
    name = value.to_s.strip
    name.empty? ? 'Unknown' : name
  end

  def normalize_age(value)
    age = Integer(value.to_s.strip, 10)
    age.negative? ? 0 : age
  rescue ArgumentError, TypeError
    0
  end

  def normalize_permission(value)
    return value if value == true || value == false

    %w[y yes true 1].include?(value.to_s.strip.downcase)
  end

  def of_age?
    @age >= 18
  end
end

class Student < Person
  attr_reader :classroom

  def initialize(age, classroom = nil, name = 'Unknown', parent_permission: true)
    super(age, name, parent_permission: parent_permission)
    @classroom = nil
    self.classroom = classroom unless classroom.nil?
  end

  def classroom=(room)
    if @classroom && !@classroom.equal?(room)
      @classroom.students.delete(self)
    end

    @classroom = room
    room.students << self if room && !room.students.include?(self)
  end

  def play_hooky
    '╰(°▽°)╯'
  end
end

class Teacher < Person
  attr_accessor :specialization

  def initialize(age, specialization = nil, name = 'Unknown', parent_permission: true)
    super(age, name, parent_permission: parent_permission)
    @specialization = specialization
  end

  def can_use_services?
    true
  end
end