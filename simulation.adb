with Ada.Text_IO; use Ada.Text_IO;
with Ada.Characters.Latin_1; use Ada.Characters.Latin_1;
with Ada.Integer_Text_IO;
with Ada.Numerics.Discrete_Random;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;

procedure Simulation is
   ----GLOBAL VARIABLES---

   Number_Of_Producers: constant Integer := 5;
   Number_Of_Assemblies: constant Integer := 3;
   Number_Of_Consumers: constant Integer := 2;

   subtype Producer_Type is Integer range 1 .. Number_Of_Producers;
   subtype Assembly_Type is Integer range 1 .. Number_Of_Assemblies;
   subtype Consumer_Type is Integer range 1 .. Number_Of_Consumers;

   --each Producer is assigned a Product that it produces
   Product_Name: constant array (Producer_Type) of Unbounded_String
     := (To_Unbounded_String("Jajka"),
         To_Unbounded_String("Woda"),
         To_Unbounded_String("Mąka"),
         To_Unbounded_String("ZiarnaKawy"),
         To_Unbounded_String("Cukier"));
   --Assembly is a collection of products
   Assembly_Name: constant array (Assembly_Type) of Unbounded_String
     := (To_Unbounded_String("Pączki"),
         To_Unbounded_String("Kawa"),
         To_Unbounded_String("Ciastko"));

   ----TASK DECLARATIONS----

   -- Producer produces determined product
   task type Producer is
      entry Start(Product: in Producer_Type; Production_Time: in Integer);
   end Producer;

   -- Consumer gets an arbitrary assembly of several products from the buffer
   -- but he/she orders it randomly
   task type Consumer is
      entry Start(Consumer_Number: in Consumer_Type;
                  Consumption_Time: in Integer);
   end Consumer;

   -- Buffer receives products from Producers and delivers Assemblies to Consumers
   task type Buffer is
      -- Accept a product to the storage (provided there is a room for it)
      entry Take(Product: in Producer_Type; Number: in Integer; Delivered : out Boolean);
      -- Deliver an assembly (provided there are enough products for it)
      entry Deliver(Assembly: in Assembly_Type; Number: out Integer);
      -- Noble Gift entry to process charity event donations
      entry Noble_Gift;
   end Buffer;

   -- Charity Event task to simulate charitable events
   task type Charity_Event is
      entry Start;
   end Charity_Event;

   P: array ( 1 .. Number_Of_Producers ) of Producer;
   K: array ( 1 .. Number_Of_Consumers ) of Consumer;
   B: Buffer;
   C: Charity_Event;

   ----TASK DEFINITIONS----

   --Producer--
   task body Producer is
      subtype Production_Time_Range is Integer range 1 .. 3;
      package Random_Production is new Ada.Numerics.Discrete_Random(Production_Time_Range);
      --  random number generator
      G: Random_Production.Generator;
      Producer_Type_Number: Integer;
      Product_Number: Integer;
      Production: Integer;
      Random_Time: Duration;
      Delivered : Boolean;
   begin
      accept Start(Product: in Producer_Type; Production_Time: in Integer) do
         --  start random number generator
         Random_Production.Reset(G);
         Product_Number := 1;
         Producer_Type_Number := Product;
         Production := Production_Time;
      end Start;
      Put_Line(ESC & "[93m" & "P: Rozpoczęto produkcje " & To_String(Product_Name(Producer_Type_Number)) & ESC & "[0m");
      loop
         Random_Time := Duration(Random_Production.Random(G));
         delay Random_Time;
         Put_Line(ESC & "[93m" & "P: Wyprodukowano produkt " & To_String(Product_Name(Producer_Type_Number))
                  & " numer "  & Integer'Image(Product_Number) & ESC & "[0m");
         -- Accept for storage

         loop
            select
                B.Take(Producer_Type_Number, Product_Number, Delivered);
                if Delivered = True then
                Put_Line(ESC & "[95m" & "Producent nr " & Integer'Image(Producer_Type_Number) &" wysłał " & To_String(Product_Name(Producer_Type_Number)) & " do magazynu..." & ESC & "[0m");
                exit;
                end if;
            else
                delay 3.0;
                Put_Line(ESC & "[95m" & "Producent nr " & Integer'Image(Producer_Type_Number) &" jest gotowy na wysłanie nowego produktu!" & ESC & "[0m");

            end select;

         end loop;

        Product_Number := Product_Number + 1;

      end loop;
   end Producer;

   --Consumer--
   task body Consumer is
      subtype Consumption_Time_Range is Integer range 4 .. 8;
      package Random_Consumption is new
        Ada.Numerics.Discrete_Random(Consumption_Time_Range);

      --each Consumer takes any (random) Assembly from the Buffer
      package Random_Assembly is new
        Ada.Numerics.Discrete_Random(Assembly_Type);

      G: Random_Consumption.Generator;
      GA: Random_Assembly.Generator;
      Consumer_Nb: Consumer_Type;
      Assembly_Number: Integer;
      Consumption: Integer;
      Assembly_Type: Integer;
      Consumer_Name: constant array (1 .. Number_Of_Consumers)
        of Unbounded_String
        := (To_Unbounded_String("Janek"),
         To_Unbounded_String("Marlena"));
   begin
      accept Start(Consumer_Number: in Consumer_Type;
                   Consumption_Time: in Integer) do
         Random_Consumption.Reset(G);
         Random_Assembly.Reset(GA);
         Consumer_Nb := Consumer_Number;
         Consumption := Consumption_Time;
      end Start;
      Put_Line(ESC & "[96m" & "C: Zawitał konsumer " & To_String(Consumer_Name(Consumer_Nb)) & ESC & "[0m");
      loop

         delay Duration(Random_Consumption.Random(G)); --  simulate consumption
         Assembly_Type := Random_Assembly.Random(GA);
         -- take an assembly for consumption
         loop
            B.Deliver(Assembly_Type, Assembly_Number);

            if Assembly_Number /= 0 then
               exit;
            end if;
            Assembly_Type := Random_Assembly.Random(GA);

            Put_Line(ESC & "[95m" & To_String(Consumer_Name(Consumer_Nb)) & " czeka na swoje " & To_String(Assembly_Name(Assembly_Type)) & " ..." & ESC & "[0m");
            delay 3.0;

         end loop;
         Put_Line(ESC & "[4;32m" & "C: " & To_String(Consumer_Name(Consumer_Nb)) & " bierze pozycje " &
                    To_String(Assembly_Name(Assembly_Type)) & " numer " &
                    Integer'Image(Assembly_Number) & ESC & "[0m");
      end loop;
   end Consumer;

   --Buffer--
   task body Buffer is
      Storage_Capacity: constant Integer := 30;
      type Storage_type is array (Producer_Type) of Integer;
      Storage: Storage_type
        := (0, 0, 0, 0, 0);
      Assembly_Content: array(Assembly_Type, Producer_Type) of Integer
        := ((2, 1, 2, 0, 2),
            (1, 2, 0, 1, 0),
            (3, 2, 2, 0, 1));
      Max_Assembly_Content: array(Producer_Type) of Integer;
      Desirable_Product_Amount : array (Producer_Type) of Integer;
      Assembly_Number: array(Assembly_Type) of Integer
        := (1, 1, 1);
      In_Storage: Integer := 0;
      To_Reduce : Integer;

      procedure Setup_Variables is
      begin
         for W in Producer_Type loop
            Max_Assembly_Content(W) := 0;
            for Z in Assembly_Type loop
               if Assembly_Content(Z, W) > Max_Assembly_Content(W) then
                  Max_Assembly_Content(W) := Assembly_Content(Z, W);
               end if;
            end loop;
         end loop;
      end Setup_Variables;

      procedure Storage_Contents is
      begin
         for W in Producer_Type loop
            Put_Line("|   Zawartość magazynu: " & Integer'Image(Storage(W)) & " "
                     & To_String(Product_Name(W)));
         end loop;
         Put_Line("|   Ilość produktów w magazynie: " & Integer'Image(In_Storage));
      end Storage_Contents;

      procedure Complete_Noble_Gift is

      begin
         for W in Producer_Type loop
            To_Reduce := Storage(W) - (Storage(W) / 2);
            Storage(W) := Storage(W) / 2;
            In_Storage := In_Storage - To_Reduce;
         end loop;
         Put_Line(ESC & "[91m" & "B: Zakończono akcję Pajacyka - rozdano połowę magazynu!!!" & ESC & "[0m");
      end Complete_Noble_Gift;

      procedure Calculate_Desirable_Product_Amount is

         Sum_Max_Assembly_Content : Integer := 0;
         Scaling_Factor : Integer;
         Sum_Desirable : Integer := 0;
         Remaining_Capacity : Integer;

         --Algorytm:
         --1. Obliczamy sumę wartości w Max_Assembly_Content, zeby następnie podzielić ją
         --przez Storage_Capacity i znalezc przelicznik do poźniejszego przeskalowania
         --2. Każdą wartość z Max_Assembly_Content skalulemy przez przelicznik i uzupełniamy tym tablicę Desirable_Product_Amount
         --3. Różnicę pomiędzy Storage_Capacity i sumę Desirable_Product_Amount rozwiązujemy tym, ze po kolei do każdej wartości w
         --Desirable_Product_Amount dodajemy po 1 sztuce

      begin
         for I in Producer_Type loop
            Sum_Max_Assembly_Content := Sum_Max_Assembly_Content + Max_Assembly_Content(I);
         end loop;

         Scaling_Factor := Storage_Capacity / Sum_Max_Assembly_Content;

         for I in Producer_Type loop
            Desirable_Product_Amount(I) := Max_Assembly_Content(I) * Scaling_Factor;
            Sum_Desirable := Sum_Desirable + Desirable_Product_Amount(I);
         end loop;

         Remaining_Capacity := Storage_Capacity - Sum_Desirable;

         while Remaining_Capacity > 0 loop
            for I in Max_Assembly_Content'Range loop
               if Remaining_Capacity > 0 then
                  Desirable_Product_Amount(I) := Desirable_Product_Amount(I) + 1;
                  Remaining_Capacity := Remaining_Capacity - 1;
               end if;
            end loop;
         end loop;


         --Do debugowania tylko (potem nie wyswietlac):
        --   Put_Line("DesirableProducts: ");
        --   for I in Max_Assembly_Content'Range loop
        --      Put_Line("Produkt " & Integer'Image(I) & ": " & Integer'Image(Desirable_Product_Amount(I)));
        --   end loop;
      end Calculate_Desirable_Product_Amount;

      function Can_Accept(Product: Producer_Type) return Boolean is
      begin
         if In_Storage >= Storage_Capacity or Storage(Product) >= Desirable_Product_Amount(Product) then
            return False;
         else
            return True;
         end if;
      end Can_Accept;

      function Can_Deliver(Assembly: Assembly_Type) return Boolean is
      begin
         for W in Producer_Type loop
            if Storage(W) < Assembly_Content(Assembly, W) then
               return False;
            end if;
         end loop;
         return True;
      end Can_Deliver;

   begin
      Put_Line(ESC & "[91m" & "B: Kawiarnia otwarta!" & ESC & "[0m");
      Setup_Variables;
      Calculate_Desirable_Product_Amount;

      loop
         select

            accept Take(Product: in Producer_Type; Number: in Integer; Delivered: out Boolean) do
               if Can_Accept(Product) then
                  Put_Line(ESC & "[96m" & "B: Kawiarnia przyjęła produkt " & To_String(Product_Name(Product)) & " numer " &
                             Integer'Image(Number)& ESC & "[0m");
                  Storage(Product) := Storage(Product) + 1;
                  In_Storage := In_Storage + 1;
                  Delivered := True;
               else
                  Put_Line(ESC & "[91m" & "B: Kawiarnia odrzuciła produkt " & To_String(Product_Name(Product)) & " numer " &
                              Integer'Image(Number)& ESC & "[0m");
                  Delivered := False;
               end if;
            end Take;
            Storage_Contents;
         or
            accept Deliver(Assembly: in Assembly_Type;
                           Number: out Integer) do
               if Can_Deliver(Assembly) then
                  Put_Line(ESC & "[92m" & "B: Wydano zamowienie pozycji " & To_String(Assembly_Name(Assembly)) & " numer " &
                             Integer'Image(Assembly_Number(Assembly))& ESC & "[0m");
                  for W in Producer_Type loop
                     Storage(W) := Storage(W) - Assembly_Content(Assembly, W);
                     In_Storage := In_Storage - Assembly_Content(Assembly, W);
                  end loop;
                  Number := Assembly_Number(Assembly);
                  Assembly_Number(Assembly) := Assembly_Number(Assembly) + 1;
               else
                  Put_Line(ESC & "[91m" & "B: Brak produktów potrzebnych do " & To_String(Assembly_Name(Assembly))& ESC & "[0m");
                  Number := 0;
               end if;
            end Deliver;
            Storage_Contents;
         or
            accept Noble_Gift do
               Complete_Noble_Gift;
            end Noble_Gift;
         or
            delay 5.0;
            Put_Line(ESC & "[92m" & "Problem z zamówieniami i dostawami! Trzeba lekko opróżnić magazyn..." & ESC & "[0m");
            declare
               Max_single_product: Integer:=0;
               Number_to_reduce: Integer:=0;
               Reduced_Amount: Integer:=0;

            begin
               for M in Producer_Type loop
                  if Storage(M)>Max_single_product then
                     Max_single_product:=Storage(M);
                     Number_to_reduce:=M;
                  end if;
               end loop;

               Reduced_Amount := Max_single_product - (Max_single_product / 2);
               Storage(Number_to_reduce):= Max_single_product / 2;
               In_Storage:= In_Storage - Reduced_Amount;
               end;
         end select;

      end loop;
   end Buffer;

   --Charity_Event--
   task body Charity_Event is
      subtype Goodness_Level_Range is Integer range 0 .. 10;
      package Random_Goodness is new Ada.Numerics.Discrete_Random(Goodness_Level_Range);
      G: Random_Goodness.Generator;
      Goodness_Of_Heart_Level: Integer;
   begin
      accept Start do
         Random_Goodness.Reset(G);
      end Start;
      Put_Line(ESC & "[92m" & "Rozpoczęto akcję fundacji Pajacyk" & ESC & "[0m");
      loop
         delay 10.0;
         Goodness_Of_Heart_Level := Random_Goodness.Random(G);
         if Goodness_Of_Heart_Level > 7 then
            Put_Line(ESC & "[92m" & "Pajacyk: Udało się uruchomić akcję rozdawania jedzenia!" & ESC & "[0m");
            B.Noble_Gift;
         else
            Put_Line(ESC & "[92m" & "Pajacyk: Niestety musimy poczekać z naszą akcją..." & ESC & "[0m");
         end if;
      end loop;
   end Charity_Event;

   ---"MAIN" FOR SIMULATION---
begin
   for I in 1 .. Number_Of_Producers loop
      P(I).Start(I, 10);
   end loop;
   for J in 1 .. Number_Of_Consumers loop
      K(J).Start(J,12);
   end loop;
   C.Start;

end Simulation;
