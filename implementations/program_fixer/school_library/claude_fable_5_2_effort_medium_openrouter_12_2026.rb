require 'date'

class Nameable
  def correct_name
    raise NotImplementedError, "#{self.class} has not implemented method '#{__method__}'"
  end
end

class Decorator < Nameable
  attr_accessor :nameable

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

  def add_student(stud)
    @students << stud unless @students.include?(stud)
    stud.classroom = self unless stud.classroom.equal?(self)
  end
end

class Person < Nameable
  attr_accessor :id, :name, :age, :rentals, :parent_permission

  def initialize(age = 0, name = 'Unknown', parent_permission: true)
    super()
    # Be tolerant of swapped (name, age) arguments
    if name.is_a?(Integer) && age.is_a?(String) && age.strip !~ /\A-?\d+\z/
      age, name = name, age
    end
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
    str = name.to_s
    str.strip.empty? ? 'Unknown' : str
  end

  def normalize_age(age)
    value =
      case age
      when Integer then age
      when Numeric then age.to_i
      when String then Integer(age.strip, 10, exception: false) || age.to_f.to_i
      else 0
      end
    value.negative? ? 0 : value
  rescue StandardError
    0
  end

  def normalize_permission(value)
    case value
    when true, false then value
    when String then %w[y yes true].include?(value.strip.downcase)
    else !value.nil?
    end
  end
end

class Student < Person
  attr_reader :classroom

  def initialize(age = 0, classroom = nil, name = 'Unknown', parent_permission: true)
    super(age, name, parent_permission: parent_permission)
    @classroom = nil
    self.classroom = classroom unless classroom.nil?
  end

  def play_hooky
    '¯\(ツ)/¯'
  end

  def classroom=(room)
    old = @classroom
    if old && !old.equal?(room) && old.respond_to?(:students) && old.students.is_a?(Array)
      old.students.delete(self)
    end
    @classroom = room
    return unless room.respond_to?(:students)

    room.students = [] if room.students.nil?
    room.students << self unless room.students.include?(self)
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

class App
  attr_reader :books, :people

  def initialize
    @books  = []
    @people = []
  end

  def list_books
    puts 'No books available' if @books.empty?
    @books.each do |bk|
      puts "title: #{bk.title}, author: #{bk.author}"
    end
  end

  def list_people
    puts 'No one has registered' if @people.empty?
    @people.each do |human|
      puts "[#{human.class}] id: #{human.id}, Name: #{human.name}, Age: #{human.age}"
    end
  end

  def create_person
    print 'Student(1) or Teacher(2)? '
    choice = read_line.downcase
    case choice
    when '1', '3', 's', 'student'
      create_student
    when '2', 't', 'teacher'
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
    print 'Parent permission? [Y/N] '
    perm = read_line.upcase
    permission = %w[Y YES].include?(perm)
    stu = Student.new(ag, nil, nm, parent_permission: permission)
    @people << stu
    puts 'Student created successfully'
    stu
  end

  def create_teacher
    print 'Name: '
    nm = read_line
    print 'Age: '
    ag = parse_age(read_line)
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
    bi = parse_index(read_line)
    puts 'Select person'
    @people.each_with_index { |p, i| puts "#{i}: #{p.name}" }
    pi = parse_index(read_line)

    unless valid_indices?(pi, bi)
      puts 'Invalid selection'
      return nil
    end

    rental = Rental.new(Date.today, @books[bi], @people[pi])
    puts 'Rental created successfully'
    rental
  end

  def list_rentals
    print 'ID of person: '
    pid = Integer(read_line, 10, exception: false)
    p_obj = @people.detect { |pr| pr.id == pid }
    if p_obj.nil?
      puts 'No person found with that ID'
      return nil
    end
    puts 'No rentals found' if p_obj.rentals.empty?
    p_obj.rentals.each { |r| puts "#{r.date} - #{r.book.title}" }
  end

  private

  def read_line
    gets.to_s.strip
  end

  def parse_age(str)
    value = Integer(str.to_s.strip, 10, exception: false)
    return 0 if value.nil? || value.negative?

    value
  end

  def parse_index(str)
    Integer(str.to_s.strip, 10, exception: false)
  end

  def valid_indices?(p_i, b_i)
    return false unless p_i.is_a?(Integer) && b_i.is_a?(Integer)

    p_i >= 0 && p_i < @people.length && b_i >= 0 && b_i < @books.length
  end
end