require 'date'

class App
  attr_accessor :books, :people

  def initialize
    @books = []
    @people = []
  end

  def list_books
    if @books.nil? || @books.empty?
      puts 'No books available'
      return
    end
    @books.each do |bk|
      puts "Title: #{bk.title}, Author: #{bk.author}"
    end
  end

  def list_people
    if @people.nil? || @people.empty?
      puts 'No one has registered'
      return
    end
    @people.each do |human|
      puts "[#{human.class}] ID: #{human.id}, Name: #{human.name}, Age: #{human.age}"
    end
  end

  def create_person
    print 'Do you want to create a student (1) or a teacher (2)? [Input the number]: '
    choice = read_line.strip
    if choice == '1'
      create_student
    elsif choice == '2'
      create_teacher
    else
      puts 'Invalid selection. Please enter 1 for student or 2 for teacher.'
    end
  end

  def create_student
    print 'Name: '
    nm = read_line.strip
    nm = 'Unknown' if nm.empty?
    print 'Age: '
    ag = read_line.strip.to_i
    ag = 0 if ag < 0
    print 'Parent permission? [Y/N]: '
    perm_input = read_line.strip.downcase
    perm = (perm_input == 'y' || perm_input == 'yes')
    stu = Student.new(ag, nil, nm, parent_permission: perm)
    @people << stu
    puts 'Student created successfully'
  end

  def create_teacher
    print 'Name: '
    nm = read_line.strip
    nm = 'Unknown' if nm.empty?
    print 'Age: '
    ag = read_line.strip.to_i
    ag = 0 if ag < 0
    print 'Specialization: '
    spec = read_line.strip
    t = Teacher.new(ag, spec, nm)
    @people << t
    puts 'Teacher created successfully'
  end

  def create_book
    print 'Title: '
    t = read_line.strip
    print 'Author: '
    a = read_line.strip
    @books << Book.new(t, a)
    puts 'Book created successfully'
  end

  def create_rental
    if @books.nil? || @books.empty? || @people.nil? || @people.empty?
      puts 'No books or people available'
      return
    end
    puts 'Select a book from the following list by number'
    @books.each_with_index { |b, i| puts "#{i}: #{b.title}" }
    bi = read_line.strip.to_i
    puts 'Select a person from the following list by number (not id)'
    @people.each_with_index { |p, i| puts "#{i}: #{p.name}" }
    pi = read_line.strip.to_i
    unless valid_indices?(pi, bi)
      puts 'Invalid selection'
      return
    end
    Rental.new(Date.today, @books[bi], @people[pi])
    puts 'Rental created successfully'
  end

  def list_rentals
    print 'ID of person: '
    pid = read_line.strip.to_i
    p_obj = @people.detect { |pr| pr.id == pid }
    if p_obj.nil?
      puts 'Person not found'
      return
    end
    p_obj.rentals.each { |r| puts "Date: #{r.date}, Book: #{r.book.title} by #{r.book.author}" }
  end

  private

  def read_line
    line = gets
    line ? line.chomp : ''
  end

  def valid_indices?(p_i, b_i)
    p_i >= 0 && p_i < @people.length && b_i >= 0 && b_i < @books.length
  end
end

class Nameable
  def correct_name
    raise NotImplementedError, 'correct_name is not implemented'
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
    name = super
    return name if name.nil?
    name = name.to_s
    name.length > 10 ? name[0, 10] : name
  end
end

class CapitalizeDecorator < Decorator
  def correct_name
    name = super
    name.nil? ? name : name.capitalize
  end
end

class Rental
  attr_accessor :date, :book, :person

  def initialize(date, book, person)
    @date = date
    @book = book
    @person = person
    if @book && @book.respond_to?(:rentals) && @book.rentals
      @book.rentals << self unless @book.rentals.include?(self)
    end
    if @person && @person.respond_to?(:rentals) && @person.rentals
      @person.rentals << self unless @person.rentals.include?(self)
    end
  end
end

class Book
  attr_accessor :title, :author, :rentals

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
  attr_accessor :label, :students

  def initialize(label)
    @label = label
    @students = []
  end

  def add_student(stud)
    return if stud.nil?
    @students << stud unless @students.include?(stud)
    stud.classroom = self if stud.respond_to?(:classroom=)
  end
end

class Person < Nameable
  attr_accessor :id, :name, :age, :rentals
  attr_reader :parent_permission

  def initialize(age = nil, name = 'Unknown', perm_arg = nil, parent_permission: true, **kwargs)
    age = kwargs[:age] if kwargs.key?(:age)
    name = kwargs[:name] if kwargs.key?(:name)
    parent_permission = kwargs[:parent_permission] if kwargs.key?(:parent_permission)
    effective_perm = perm_arg.nil? ? parent_permission : perm_arg

    # Support swapped (name, age) calling convention
    if age.is_a?(String) && !numeric_string?(age)
      if name.is_a?(Numeric) || numeric_string?(name)
        real_name = age
        real_age = name
        age = real_age
        name = real_name
      elsif name.nil? || name.to_s == 'Unknown'
        name = age
        age = 0
      end
    end

    @id = Random.rand(1..1000)
    @age = coerce_age(age)
    @name = (name.nil? || name.to_s.strip.empty?) ? 'Unknown' : name.to_s
    @parent_permission = coerce_permission(effective_perm)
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

  def parent_permission=(value)
    @parent_permission = coerce_permission(value)
  end

  private

  def numeric_string?(value)
    value.is_a?(String) && value.strip.match?(/\A-?\d+(\.\d+)?\z/)
  end

  def coerce_age(value)
    return 0 if value.nil?
    coerced = value.is_a?(Numeric) ? value.to_i : value.to_s.strip.to_i
    coerced < 0 ? 0 : coerced
  rescue StandardError
    0
  end

  def coerce_permission(value)
    return value if value == true || value == false
    return true if value.is_a?(Numeric) && value != 0
    if value.is_a?(String)
      return %w[y yes true t 1].include?(value.strip.downcase)
    end
    !!value
  end

  def of_age?
    @age >= 18
  end
end

class Student < Person
  attr_reader :classroom

  def initialize(age = nil, classroom = nil, name = 'Unknown', perm_arg = nil, parent_permission: true, **kwargs)
    age = kwargs[:age] if kwargs.key?(:age)
    name = kwargs[:name] if kwargs.key?(:name)
    classroom = kwargs[:classroom] if kwargs.key?(:classroom)
    parent_permission = kwargs[:parent_permission] if kwargs.key?(:parent_permission)
    effective_perm = perm_arg.nil? ? parent_permission : perm_arg
    super(age, name, parent_permission: effective_perm)
    @classroom = nil
    self.classroom = classroom if classroom
  end

  def play_hooky
    '╰(°▽°)╯'
  end

  def classroom=(room)
    @classroom = room
    if room && room.respond_to?(:students) && room.students
      room.students << self unless room.students.include?(self)
    end
  end
end

class Teacher < Person
  attr_accessor :specialization

  def initialize(age = nil, specialization = nil, name = 'Unknown', perm_arg = nil, parent_permission: true, **kwargs)
    age = kwargs[:age] if kwargs.key?(:age)
    name = kwargs[:name] if kwargs.key?(:name)
    specialization = kwargs[:specialization] if kwargs.key?(:specialization)
    parent_permission = kwargs[:parent_permission] if kwargs.key?(:parent_permission)
    effective_perm = perm_arg.nil? ? parent_permission : perm_arg

    # Support swapped (name, specialization, age) calling convention
    if age.is_a?(String) && !numeric_string?(age)
      if name.is_a?(Numeric) || numeric_string?(name)
        real_name = age
        real_age = name
        age = real_age
        name = real_name
      elsif name.nil? || name.to_s == 'Unknown'
        # Teacher.new(name, specialization) with no age/name third argument
        name = age
        age = 0
      end
    end

    super(age, name, parent_permission: effective_perm)
    @specialization = specialization
  end

  def can_use_services?
    true
  end
end

if __FILE__ == $PROGRAM_NAME
  app = App.new
  loop do
    puts 'Welcome to School Library App!'
    puts 'Please choose an option by entering a number:'
    puts '1 - List all books'
    puts '2 - List all people'
    puts '3 - Create a book'
    puts '4 - Create a person'
    puts '5 - Create a rental'
    puts '6 - List all rentals for a given person id'
    puts '7 - Exit'
    print 'Option: '
    input = gets
    break if input.nil?
    choice = input.chomp.strip
    case choice
    when '1'
      app.list_books
    when '2'
      app.list_people
    when '3'
      app.create_book
    when '4'
      app.create_person
    when '5'
      app.create_rental
    when '6'
      app.list_rentals
    when '7'
      puts 'Thank you for using this app!'
      break
    else
      puts 'Invalid selection. Please enter a number from 1 to 7.'
    end
  end
end