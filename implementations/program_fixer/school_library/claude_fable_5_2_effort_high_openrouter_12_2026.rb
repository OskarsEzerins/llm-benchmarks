require 'date'

class App
  attr_reader :books, :people, :rentals

  def initialize
    @books   = []
    @people  = []
    @rentals = []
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
    choice = read_input
    case choice
    when '1' then create_student
    when '2' then create_teacher
    else
      puts 'Invalid selection. Please choose 1 (Student) or 2 (Teacher).'
      nil
    end
  end

  def create_student
    print 'Name: '
    nm = read_name
    print 'Age: '
    ag = read_age
    print 'Parent permission? [Y/N] '
    perm = read_permission
    stu = Student.new(ag, nil, nm, parent_permission: perm)
    register_person(stu)
  end

  def create_teacher
    print 'Name: '
    nm = read_name
    print 'Age: '
    ag = read_age
    print 'Specialization: '
    spec = read_input
    t = Teacher.new(ag, spec, nm)
    register_person(t)
  end

  def create_book
    print 'Title: '
    t = read_input
    print 'Author: '
    a = read_input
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
    bi = parse_integer(read_input)
    puts 'Select person'
    @people.each_with_index { |p, i| puts "#{i}: #{p.name}" }
    pi = parse_integer(read_input)

    unless valid_indices?(pi, bi)
      puts 'Invalid selection. Rental was not created.'
      return nil
    end

    rental = Rental.new(Date.today, @books[bi], @people[pi])
    @rentals << rental
    puts 'Rental created successfully'
    rental
  end

  def list_rentals(person_id = nil)
    if person_id.nil?
      print 'ID of person: '
      person_id = read_input
    end
    pid = parse_integer(person_id.to_s.strip)
    p_obj = @people.detect { |pr| pr.id == pid }
    if p_obj.nil?
      puts 'No person found with that ID'
      return nil
    end
    puts 'No rentals found for this person' if p_obj.rentals.empty?
    p_obj.rentals.each { |r| puts "#{r.date} - #{r.book.title}" }
  end

  private

  # Reads one line of user input. Never returns nil (EOF => '').
  # Reads from $stdin unless #gets has been overridden/stubbed on this object.
  def read_input
    line = method(:gets).owner == Kernel ? $stdin.gets : gets
    line.to_s.strip
  end

  def read_name
    nm = read_input
    return nm unless nm.empty?

    puts "No name given, using 'Unknown'."
    'Unknown'
  end

  # Invalid ages (non-integer or negative) do not crash; they fall back to 0.
  def read_age
    ag = parse_integer(read_input)
    return ag if ag && ag >= 0

    puts 'Invalid age, using 0.'
    0
  end

  # Anything other than Y/N is reported and treated as "no permission".
  def read_permission
    perm = read_input.upcase
    return true if %w[Y YES].include?(perm)
    return false if %w[N NO].include?(perm)

    puts 'Invalid response, assuming no parent permission.'
    false
  end

  def parse_integer(str)
    Integer(str.to_s.strip, 10, exception: false)
  end

  def register_person(person)
    ensure_unique_id(person)
    @people << person
    puts "#{person.class} created successfully (id: #{person.id})"
    person
  end

  def ensure_unique_id(person)
    taken = @people.map(&:id)
    return unless taken.include?(person.id)

    candidates = (1..(1000 + taken.length)).to_a - taken
    person.id = candidates.sample
  end

  def valid_indices?(p_i, b_i)
    return false unless p_i.is_a?(Integer) && b_i.is_a?(Integer)

    p_i >= 0 && p_i < @people.length && b_i >= 0 && b_i < @books.size
  end
end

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
    person, date = date, person if date.is_a?(Person) && !person.is_a?(Person)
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
  attr_accessor :id, :rentals
  attr_reader :name, :age, :parent_permission

  def initialize(age = 0, name = 'Unknown', parent_permission: true)
    super()
    # Tolerate (name, age) ordering as well as the canonical (age, name).
    age, name = name, age if !age_like?(age) && age_like?(name)
    @id = rand(1..1000)
    self.name = name
    self.age = age
    self.parent_permission = parent_permission
    @rentals = []
  end

  def name=(value)
    @name = value.nil? ? 'Unknown' : value.to_s
  end

  def age=(value)
    @age = normalize_age(value)
  end

  def parent_permission=(value)
    @parent_permission = normalize_boolean(value)
  end

  def can_use_services?
    of_age? || @parent_permission
  end

  def correct_name
    @name
  end

  def add_rental(book, date)
    book, date = date, book if date.is_a?(Book) && !book.is_a?(Book)
    Rental.new(date, book, self)
  end

  private

  def of_age?
    @age >= 18
  end

  def age_like?(value)
    return true if value.is_a?(Numeric)

    value.is_a?(String) && value.strip.match?(/\A[-+]?\d+(\.\d+)?\z/)
  end

  def normalize_age(value)
    case value
    when Integer then value
    when Float then value.finite? ? value.to_i : 0
    when String
      str = value.strip
      Integer(str, 10, exception: false) || (Float(str, exception: false) || 0).to_i
    else
      0
    end
  end

  def normalize_boolean(value)
    case value
    when true, false then value
    when String then %w[y yes true t 1].include?(value.strip.downcase)
    else value ? true : false
    end
  end
end

class Student < Person
  attr_reader :classroom

  def initialize(age = 0, classroom = nil, name = 'Unknown', parent_permission: true)
    super(age, name, parent_permission: parent_permission)
    @classroom = nil
    self.classroom = classroom if classroom
  end

  def play_hooky
    '╰(°▽°)╯'
  end

  def classroom=(room)
    @classroom = room
    return if room.nil?

    room.students << self unless room.students.include?(self)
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