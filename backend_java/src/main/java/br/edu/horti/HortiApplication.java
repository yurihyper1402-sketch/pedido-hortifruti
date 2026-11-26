package br.edu.horti;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.scheduling.annotation.EnableScheduling;

@SpringBootApplication
@EnableScheduling
public class HortiApplication {
    public static void main(String[] args) {
        SpringApplication.run(HortiApplication.class, args);
    }
}
