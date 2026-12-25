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

class Person < Nameable
  attr_reader :id, :age, :rentals, :parent_permission
  attr_accessor :name

  @@next_id = 0

  def initialize(age = 0, name = 'Unknown', parent_permission: true)
    @@next_id += 1
    @id = @@next_id
    @name = name.nil? || name.to_s.strip.empty? ? 'Unknown' : name.to_s
    self.age = age
    self.parent_permission = parent_permission
    @rentals = []
  end

  def age=(value)
    parsed = begin
      Integer(value.to_s, 10)
    rescue ArgumentError, TypeError
      nil
    end
    @age = parsed && parsed >= 0 ? parsed : 0
  end

  def parent_permission=(value)
    @parent_permission = (value == true)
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
    self.classroom = classroom if classroom
  end

  def play_hooky
    '╰(°▽°)╯'
  end

  def classroom=(room)
    return if @classroom.equal?(room)

    @classroom.students.delete(self) if @classroom
    @classroom = room
    room.students << self if room && !room.students.include?(self)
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

class Classroom
  attr_accessor :label
  attr_reader :students

  def initialize(label)
    @label = label
    @students = []
  end

  def add_student(student)
    student.classroom = self
    @students << student unless @students.include?(student)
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
    case read_line
    when '1' then create_student
    when '2' then create_teacher
    else puts 'Invalid selection'
    end
  end

  def create_student
    print 'Name: '
    name = read_line
    print 'Age: '
    age = parse_nonnegative_integer(read_line)
    unless age
      puts 'Invalid age'
      return
    end

    print 'Parent permission? [Y/N]: '
    permission = read_line&.upcase
    unless %w[Y N].include?(permission)
      puts 'Invalid parent permission'
      return
    end

    student = Student.new(age, nil, name, parent_permission: permission == 'Y')
    @people << student
    student
  end

  def create_teacher
    print 'Name: '
    name = read_line
    print 'Age: '
    age = parse_nonnegative_integer(read_line)
    unless age
      puts 'Invalid age'
      return
    end

    print 'Specialization: '
    specialization = read_line
    teacher = Teacher.new(age, specialization, name)
    @people << teacher
    teacher
  end

  def create_book
    print 'Title: '
    title = read_line
    print 'Author: '
    author = read_line
    book = Book.new(title, author)
    @books << book
    book
  end

  def create_rental
    if @books.empty? || @people.empty?
      puts 'Books and people are required to create a rental'
      return
    end

    puts 'Select a book'
    @books.each_with_index { |book, index| puts "#{index}: #{book.title}" }
    book_index = parse_nonnegative_integer(read_line)

    puts 'Select person'
    @people.each_with_index { |person, index| puts "#{index}: #{person.name}" }
    person_index = parse_nonnegative_integer(read_line)

    unless valid_indices?(person_index, book_index)
      puts 'Invalid selection'
      return
    end

    print 'Date: '
    date = read_line
    return if date.nil? || date.empty?

    Rental.new(date, @books[book_index], @people[person_index])
  end

  def list_rentals
    print 'ID of person: '
    id = parse_nonnegative_integer(read_line)
    person = @people.find { |entry| entry.id == id }
    unless person
      puts 'Person not found'
      return
    end

    person.rentals.each do |rental|
      puts "#{rental.date} - #{rental.book.title}"
    end
  end

  private

  def read_line
    gets&.strip
  end

  def parse_nonnegative_integer(value)
    return nil unless value && value.match?(/\A\d+\z/)

    value.to_i
  end

  def valid_indices?(person_index, book_index)
    person_index.is_a?(Integer) && book_index.is_a?(Integer) &&
      person_index >= 0 && person_index < @people.length &&
      book_index >= 0 && book_index < @books.length
  end
end