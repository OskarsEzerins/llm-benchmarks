require 'date'

class Nameable
  def correct_name
    raise NotImplementedError, "#{self.class} has not implemented method '#{__method__}'"
  end
end

class Decorator < Nameable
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
    @date   = date
    @book   = book
    @person = person
    book.rentals << self
    person.rentals << self
  end
end

class Book
  attr_accessor :title, :author, :rentals

  def initialize(title, author)
    @title   = title
    @author  = author
    @rentals = []
  end

  def add_rental(person, date)
    Rental.new(date, self, person)
  end
end

class Classroom
  attr_accessor :label, :students

  def initialize(label)
    @label    = label
    @students = []
  end

  def add_student(student)
    @students << student unless @students.include?(student)
    student.classroom = self unless student.classroom.equal?(self)
  end
end

class Person < Nameable
  attr_accessor :id, :name, :age, :rentals, :parent_permission

  def initialize(age = 0, name = 'Unknown', parent_permission: true)
    super()
    @id = rand(1..1000)
    @name = normalize_name(name)
    @age = normalize_age(age)
    @parent_permission = normalize_permission(parent_permission)
    @rentals = []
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

  def normalize_name(name)
    str = name.to_s.strip
    str.empty? ? 'Unknown' : str
  end

  def normalize_age(age)
    value =
      case age
      when Integer then age
      when Numeric then age.to_i
      else
        begin
          Integer(age.to_s.strip, 10)
        rescue ArgumentError, TypeError
          0
        end
      end
    value.negative? ? 0 : value
  rescue StandardError
    0
  end

  def normalize_permission(value)
    return true if value == true
    return false if value.nil? || value == false
    return %w[y yes true].include?(value.strip.downcase) if value.is_a?(String)

    true
  end
end

class Student < Person
  attr_reader :classroom

  def initialize(age, classroom = nil, name = 'Unknown', parent_permission: true)
    super(age, name, parent_permission: parent_permission)
    @classroom = nil
    self.classroom = classroom unless classroom.nil?
  end

  def play_hooky
    '¯\(ツ)/¯'
  end

  def classroom=(room)
    @classroom = room
    return unless room.respond_to?(:students) && room.students.is_a?(Array)

    room.students << self unless room.students.include?(self)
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

class App
  attr_reader :books, :people

  def initialize
    @books  = []
    @people = []
  end

  def list_books
    if @books.empty?
      puts 'No books available'
      return
    end
    @books.each do |bk|
      puts "Title: #{bk.title}, Author: #{bk.author}"
    end
  end

  def list_people
    if @people.empty?
      puts 'No one has registered'
      return
    end
    @people.each do |human|
      puts "[#{human.class}] id: #{human.id}, Name: #{human.name}, Age: #{human.age}"
    end
  end

  def create_person
    print 'Student(1) or Teacher(2)? '
    choice = read_line
    case choice
    when '1'
      create_student
    when '2'
      create_teacher
    else
      puts 'Invalid selection'
      nil
    end
  end

  def create_student
    print 'Name: '
    nm = read_line
    print 'Age: '
    ag = parse_age(read_line)
    if ag.nil?
      puts 'Invalid age'
      return nil
    end
    print 'Parent permission? [Y/N] '
    answer = read_line.upcase
    perm =
      case answer
      when 'Y', 'YES' then true
      when 'N', 'NO' then false
      else
        puts 'Invalid response, assuming no parent permission'
        false
      end
    stu = Student.new(ag, nil, nm, parent_permission: perm)
    @people << stu
    puts 'Student created successfully'
    stu
  end

  def create_teacher
    print 'Name: '
    nm = read_line
    print 'Age: '
    ag = parse_age(read_line)
    if ag.nil?
      puts 'Invalid age'
      return nil
    end
    print 'Specialization: '
    spec = read_line
    t = Teacher.new(ag, spec, nm)
    @people << t
    puts 'Teacher created successfully'
    t
  end

  def create_book
    print 'Title: '
    t = read_line
    print 'Author: '
    a = read_line
    book = Book.new(t, a)
    @books << book
    puts 'Book created successfully'
    book
  end

  def create_rental
    if @books.empty?
      puts 'No books available'
      return nil
    end
    if @people.empty?
      puts 'No one has registered'
      return nil
    end

    puts 'Select a book'
    @books.each_with_index { |b, i| puts "#{i}: #{b.title}" }
    bi = parse_integer(read_line)
    puts 'Select person'
    @people.each_with_index { |p, i| puts "#{i}: #{p.name}" }
    pi = parse_integer(read_line)

    unless valid_indices?(pi, bi)
      puts 'Invalid selection'
      return nil
    end

    rental = Rental.new(Date.today.to_s, @books[bi], @people[pi])
    puts 'Rental created successfully'
    rental
  end

  def list_rentals
    print 'ID of person: '
    pid = parse_integer(read_line)
    p_obj = @people.detect { |pr| pr.id == pid }
    if p_obj.nil?
      puts 'Person not found'
      return
    end
    puts 'No rentals found' if p_obj.rentals.empty?
    p_obj.rentals.each { |r| puts "#{r.date} - #{r.book.title}" }
  end

  private

  def read_line
    gets.to_s.strip
  end

  def parse_integer(str)
    Integer(str.to_s.strip, 10)
  rescue ArgumentError, TypeError
    nil
  end

  def parse_age(str)
    value = parse_integer(str)
    return nil if value.nil? || value.negative?

    value
  end

  def valid_indices?(p_i, b_i)
    return false unless p_i.is_a?(Integer) && b_i.is_a?(Integer)

    p_i >= 0 && p_i < @people.length && b_i >= 0 && b_i < @books.length
  end
end